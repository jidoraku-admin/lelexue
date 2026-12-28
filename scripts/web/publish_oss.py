#!/usr/bin/env python3
"""前端发布到阿里云 OSS（WBS S-68-c）。入口见 publish_oss.sh。

用法：scripts/web/publish_oss.sh [--upload] [--prefix 前缀] [--website-xml out.xml] [构建目录，默认 dist/web]
默认干跑：只列出会传的对象、缓存策略与 SPA 回退规则，不联网。带 --upload 才真传。
规则：
  1. 缓存：入口文件（index.html、flutter_bootstrap.js、flutter_service_worker.js、version.json、manifest.json）
     Cache-Control: no-cache；文件名里已带 8 位以上十六进制哈希的文件长缓存 immutable；
     其余文件（Flutter 产物默认不带哈希名，靠 ?v= 版本参数与 service worker 校验）短缓存 max-age=300。
  2. 上传顺序：先传非入口文件，最后传入口文件，避免入口先指向还没传完的资源。
  3. SPA 回退：OSS 静态网站托管配置 ErrorDocument=index.html，并为五科各加一条 404 内部重定向规则
     （math/ 下任何 404 返回 math/index.html），使直达路径刷新不 404。规则写成 XML（--website-xml），
     --upload 时随 PUT ?website 一并应用。
  4. 密钥只读环境变量 OSS_ACCESS_KEY_ID、OSS_ACCESS_KEY_SECRET；桶与端点读 OSS_BUCKET、OSS_ENDPOINT。
     不接受命令行密钥参数，不打印密钥，只打印异常类型。
只用标准库。退出码：缺环境变量、构建目录不合格或上传失败为 1。
"""
import argparse
import os
import re
import sys
import urllib.request
import xml.etree.ElementTree as ET
from email.utils import formatdate
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "assets"))
from upload_media import sign  # noqa: E402  复用 OSS 签名

SUBJECTS = ("english", "math", "chinese", "physics", "chemistry")
ENTRY = {"index.html", "flutter_bootstrap.js", "flutter_service_worker.js", "version.json", "manifest.json"}
NO_CACHE = "no-cache"
IMMUTABLE = "public, max-age=31536000, immutable"
SHORT = "public, max-age=300"
HASHED = re.compile(r"[.\-_][0-9a-f]{8,}\.[A-Za-z0-9]+$")
MIME = dict([
    (".html", "text/html; charset=utf-8"), (".js", "application/javascript"), (".json", "application/json"),
    (".wasm", "application/wasm"), (".png", "image/png"), (".jpg", "image/jpeg"), (".svg", "image/svg+xml"),
    (".ico", "image/x-icon"), (".css", "text/css"), (".otf", "font/otf"), (".ttf", "font/ttf"),
    (".woff2", "font/woff2"), (".mp3", "audio/mpeg"), (".ogg", "audio/ogg"), (".wav", "audio/wav"),
    (".txt", "text/plain; charset=utf-8"),
])
ENV_KEYS = ("OSS_ACCESS_KEY_ID", "OSS_ACCESS_KEY_SECRET", "OSS_BUCKET", "OSS_ENDPOINT")


def cache_control(rel: str) -> str:
    name = rel.rsplit("/", 1)[-1]
    if name in ENTRY:
        return NO_CACHE
    if HASHED.search(name):
        return IMMUTABLE
    return SHORT


def check_build(root: Path):
    """构建目录必须有 hub 根入口和五科入口（build_web.sh 的产物）。返回缺失列表。"""
    need = ["index.html"] + ["%s/index.html" % s for s in SUBJECTS]
    return [n for n in need if not (root / n).is_file()]


def plan(root: Path, prefix: str):
    """返回 [(本地路径, 对象键, 缓存策略, 大小)]，非入口在前、入口在后。_redirects 是 Cloudflare 专用，不传。"""
    items = []
    for f in sorted(x for x in root.rglob("*") if x.is_file()):
        rel = f.relative_to(root).as_posix()
        if rel in ("_redirects", "_headers"):
            continue
        key = "/".join(p for p in (prefix.strip("/"), rel) if p)
        items.append((f, key, cache_control(rel), f.stat().st_size))
    items.sort(key=lambda i: i[0].name in ENTRY)  # 稳定排序：入口最后
    return items


def _pre(prefix: str) -> str:
    return prefix.strip("/") + "/" if prefix.strip("/") else ""


def website_xml(prefix: str = "") -> str:
    pre = _pre(prefix)
    rules = []
    for i, s in enumerate(SUBJECTS, 1):
        rules.append(
            "    <RoutingRule>\n"
            "      <RuleNumber>%d</RuleNumber>\n"
            "      <Condition><KeyPrefixEquals>%s%s/</KeyPrefixEquals>"
            "<HttpErrorCodeReturnedEquals>404</HttpErrorCodeReturnedEquals></Condition>\n"
            "      <Redirect><RedirectType>Internal</RedirectType>"
            "<ReplaceKeyWith>%s%s/index.html</ReplaceKeyWith></Redirect>\n"
            "    </RoutingRule>\n" % (i, pre, s, pre, s))
    return ('<WebsiteConfiguration>\n  <IndexDocument><Suffix>index.html</Suffix></IndexDocument>\n'
            '  <ErrorDocument><Key>%sindex.html</Key><HttpStatus>200</HttpStatus></ErrorDocument>\n'
            '  <RoutingRules>\n%s  </RoutingRules>\n</WebsiteConfiguration>\n' % (pre, "".join(rules)))


def resolve(keys, xml_text: str, path: str, prefix: str = ""):
    """本地模拟 OSS 静态网站：按 xml 里的规则解析请求路径，返回 (状态码, 实际对象键)。"""
    root = ET.fromstring(xml_text)
    pre = _pre(prefix)
    key = pre + path.lstrip("/")
    if key == pre or key.endswith("/"):
        key += root.findtext("IndexDocument/Suffix")
    if key in keys:
        return 200, key
    for r in root.findall("RoutingRules/RoutingRule"):
        if (key.startswith(r.findtext("Condition/KeyPrefixEquals"))
                and r.findtext("Condition/HttpErrorCodeReturnedEquals") == "404"
                and r.findtext("Redirect/RedirectType") == "Internal"):
            return 200, r.findtext("Redirect/ReplaceKeyWith")
    return int(root.findtext("ErrorDocument/HttpStatus") or 404), root.findtext("ErrorDocument/Key")


def _put(env, sub: str, key: str, body: bytes, ctype: str, extra, opener):
    """sub 为空时传对象 key；sub 为 ?website 时设置网站配置。"""
    date = formatdate(usegmt=True)
    resource = "/%s/%s%s" % (env["OSS_BUCKET"], key, sub)
    auth = sign(env["OSS_ACCESS_KEY_SECRET"], "PUT", ctype, date, resource)
    headers = {"Date": date, "Content-Type": ctype, "Authorization": "OSS %s:%s" % (env["OSS_ACCESS_KEY_ID"], auth)}
    headers.update(extra)
    req = urllib.request.Request("https://%s.%s/%s%s" % (env["OSS_BUCKET"], env["OSS_ENDPOINT"], key, sub),
                                 data=body, method="PUT", headers=headers)
    with opener(req, timeout=300) as r:
        return r.status


def main(argv=None, env=None, opener=urllib.request.urlopen) -> int:
    env = os.environ if env is None else env
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("build_dir", nargs="?", default="dist/web")
    ap.add_argument("--prefix", default="")
    ap.add_argument("--website-xml")
    ap.add_argument("--upload", action="store_true", help="真传；不带则只干跑")
    a = ap.parse_args(argv)

    root = Path(a.build_dir)
    missing = check_build(root) if root.is_dir() else ["(构建目录不存在)"]
    if missing:
        print("构建目录不合格，缺：" + "、".join(missing) + "（先跑 scripts/web/build_web.sh）", file=sys.stderr)
        return 1
    items = plan(root, a.prefix)
    xml = website_xml(a.prefix)
    if a.website_xml:
        Path(a.website_xml).write_text(xml, encoding="utf-8")
    print("%s：%d 个文件，%.2f MB" % ("上传" if a.upload else "干跑", len(items), sum(i[3] for i in items) / 1048576))
    if a.upload:
        lost = [k for k in ENV_KEYS if not env.get(k)]
        if lost:
            print("缺环境变量：" + "、".join(lost), file=sys.stderr)
            return 1
    fail = 0
    for path, key, cc, size in items:
        if not a.upload:
            print("  将传 %s (%d B) Cache-Control: %s" % (key, size, cc))
            continue
        try:
            _put(env, "", key, path.read_bytes(), MIME.get(path.suffix.lower(), "application/octet-stream"),
                 {"Cache-Control": cc}, opener)
            print("  已传 " + key)
        except Exception as e:  # 只打印异常类型，避免泄露签名与请求头
            fail += 1
            print("  失败 %s: %s" % (key, type(e).__name__), file=sys.stderr)
    if a.upload and not fail:
        try:
            _put(env, "?website", "", xml.encode(), "application/xml", {}, opener)
            print("  已应用静态网站托管与 SPA 回退规则")
        except Exception as e:
            fail += 1
            print("  应用网站配置失败: %s" % type(e).__name__, file=sys.stderr)
    elif not a.upload:
        print("SPA 回退规则（干跑，未应用）：\n" + xml)
    return 1 if fail else 0


if __name__ == "__main__":
    sys.exit(main())
