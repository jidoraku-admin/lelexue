#!/usr/bin/env python3
"""媒体上传脚本（WBS S-67-b，决定 0086）：把公开教学媒体传到对象存储（阿里云 OSS）。

用法：
  python3 scripts/assets/upload_media.py [--version v1] [--prefix media] [--manifest out.json] 目录或文件 ...
  默认只做干跑：列出会传什么、对象键、大小，不联网。带 --upload 才真传。
规则：
  1. 对象键 = <前缀>/<版本>/<相对路径，文件名插入内容哈希前 8 位>，如 media/v1/audio/a1.3f2c9d10.mp3；
     内容变则键变，所以可设一年长缓存（Cache-Control: public, max-age=31536000, immutable）。
  2. 密钥只读环境变量 OSS_ACCESS_KEY_ID、OSS_ACCESS_KEY_SECRET；桶与端点读 OSS_BUCKET、OSS_ENDPOINT
     （如 oss-cn-hangzhou.aliyuncs.com）。不接受命令行密钥参数，不打印密钥。
  3. 只允许音频、视频、字幕等公开教学媒体扩展名；路径含录音、学生、用户等目录一律拒绝（0086 第 4 条）。
  4. 结束写地址清单（--manifest，干跑也可写）：本地相对路径到对象键的 JSON 映射，
     客户端把 StoryFilmConfig.baseUrl 与音频前缀配成 https://<桶域名或 CDN>/ 即可拼出地址。
只用标准库。退出码：有拒绝项或上传失败为 1。
"""
import argparse
import base64
import hashlib
import hmac
import json
import os
import sys
import urllib.request
from email.utils import formatdate
from pathlib import Path

ALLOWED = {".mp3", ".wav", ".ogg", ".m4a", ".aac", ".mp4", ".webm", ".mov", ".vtt", ".srt", ".json"}
DENY_PARTS = ("record", "student", "user", "upload", "private", "录音", "学生", "用户")
CACHE = "public, max-age=31536000, immutable"
MIME = dict([
    (".mp3", "audio/mpeg"), (".wav", "audio/wav"), (".ogg", "audio/ogg"), (".m4a", "audio/mp4"),
    (".aac", "audio/aac"), (".mp4", "video/mp4"), (".webm", "video/webm"), (".mov", "video/quicktime"),
    (".vtt", "text/vtt"), (".srt", "application/x-subrip"), (".json", "application/json"),
])
ENV_KEYS = ("OSS_ACCESS_KEY_ID", "OSS_ACCESS_KEY_SECRET", "OSS_BUCKET", "OSS_ENDPOINT")


def deny_reason(rel: Path):
    if rel.suffix.lower() not in ALLOWED:
        return "扩展名 %s 不是公开教学媒体" % (rel.suffix or "(无)")
    for part in rel.parts[:-1]:
        low = part.lower()
        if any(d in low for d in DENY_PARTS):
            return "路径含 %s，学生数据与录音不进桶（0086）" % part
    return None


def file_hash(p: Path) -> str:
    h = hashlib.sha256()
    with p.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()[:8]


def object_key(prefix: str, version: str, rel: Path, digest: str) -> str:
    name = "%s.%s%s" % (rel.stem, digest, rel.suffix.lower())
    parts = [x for x in (prefix.strip("/"), version.strip("/"), *rel.parent.parts, name) if x]
    return "/".join(parts)


def plan(inputs, prefix: str, version: str):
    """返回 (条目列表, 拒绝列表)。条目为 (本地路径, 相对路径, 对象键, 大小)。"""
    items, rejected = [], []
    for raw in inputs:
        root = Path(raw)
        if root.is_file():
            files = [root]
            rel_of = lambda f: Path(f.name)
            check_of = lambda f: Path(*f.parts[-3:])  # 带上最近两级目录名
        else:
            files = sorted(x for x in root.rglob("*") if x.is_file())
            rel_of = lambda f: Path(root.name) / f.relative_to(root)
            check_of = rel_of
        for f in files:
            reason = deny_reason(check_of(f))
            if reason:
                rejected.append((str(f), reason))
                continue
            rel = rel_of(f)
            items.append((f, rel, object_key(prefix, version, rel, file_hash(f)), f.stat().st_size))
    return items, rejected


def sign(secret: str, verb: str, content_type: str, date: str, resource: str) -> str:
    s = "%s\n\n%s\n%s\n%s" % (verb, content_type, date, resource)
    return base64.b64encode(hmac.new(secret.encode(), s.encode(), hashlib.sha1).digest()).decode()


def put_object(env, key: str, path: Path, opener=urllib.request.urlopen) -> int:
    bucket, endpoint = env["OSS_BUCKET"], env["OSS_ENDPOINT"]
    ctype = MIME.get(path.suffix.lower(), "application/octet-stream")
    date = formatdate(usegmt=True)
    auth = sign(env["OSS_ACCESS_KEY_SECRET"], "PUT", ctype, date, "/%s/%s" % (bucket, key))
    req = urllib.request.Request(
        "https://%s.%s/%s" % (bucket, endpoint, key), data=path.read_bytes(), method="PUT",
        headers={"Date": date, "Content-Type": ctype, "Cache-Control": CACHE,
                 "Authorization": "OSS %s:%s" % (env["OSS_ACCESS_KEY_ID"], auth)})
    with opener(req, timeout=300) as r:
        return r.status


def main(argv=None, env=None, opener=urllib.request.urlopen) -> int:
    env = os.environ if env is None else env
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("inputs", nargs="+")
    ap.add_argument("--version", default="v1")
    ap.add_argument("--prefix", default="media")
    ap.add_argument("--manifest")
    ap.add_argument("--upload", action="store_true", help="真传；不带则只干跑")
    a = ap.parse_args(argv)

    items, rejected = plan(a.inputs, a.prefix, a.version)
    for p, why in rejected:
        print("拒绝 %s: %s" % (p, why), file=sys.stderr)
    total = sum(i[3] for i in items)
    print("%s：%d 个文件，%.2f MB" % ("上传" if a.upload else "干跑", len(items), total / 1048576))
    if a.upload:
        missing = [k for k in ENV_KEYS if not env.get(k)]
        if missing:
            print("缺环境变量：" + "、".join(missing), file=sys.stderr)
            return 1
    fail = 0
    for path, rel, key, size in items:
        if not a.upload:
            print("  将传 %s -> %s (%d B)" % (rel.as_posix(), key, size))
            continue
        try:
            put_object(env, key, path, opener)
            print("  已传 " + key)
        except Exception as e:  # 只打印异常类型，避免泄露签名与请求头
            fail += 1
            print("  失败 %s: %s" % (key, type(e).__name__), file=sys.stderr)
    if a.manifest:
        data = dict((r.as_posix(), k) for _, r, k, _ in items)
        Path(a.manifest).write_text(json.dumps(data, ensure_ascii=False, indent=2, sort_keys=True), encoding="utf-8")
    return 1 if (rejected or fail) else 0


if __name__ == "__main__":
    sys.exit(main())
