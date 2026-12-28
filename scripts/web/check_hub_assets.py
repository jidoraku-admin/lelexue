#!/usr/bin/env python3
"""hub 网页构建资源 404 检查（S-81-h）。

读取 <build/web>/assets/AssetManifest.bin（Flutter 标准编码）与 FontManifest.json，
把五科与 packages/shared 声明过的音频、音效、图片、动画、字体等资源逐个用 HTTP 请求一遍
（起本地静态服务，URL 与浏览器一致：/assets/<资源键>），非 200 即 404 清单项。
另做一项静态提示（不致命）：Dart 源码里「裸路径」媒体字面量，若 manifest 里只有带
packages/<包>/ 前缀的同名资源，则在浏览器里按裸路径请求会 404（英语配音 cat.wav 即此类）。

放行清单：scripts/web/asset_404_allowlist.txt，每行「资源键  # 理由」，必须写理由。
用法：check_hub_assets.py [build/web 目录，默认 apps/hub/build/web] [--allowlist 文件]
退出码：0 通过；1 有未放行的 404；2 产物缺失。
运行时请求（Playwright 点进页面收集）需要浏览器，云端槽未安装，见 PR 描述。
"""
import functools
import http.server
import json
import re
import struct
import sys
import threading
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SUBJECTS = ("english", "math", "chinese", "physics", "chemistry")
MEDIA = (".wav", ".mp3", ".ogg", ".m4a", ".png", ".jpg", ".jpeg", ".webp", ".gif", ".svg", ".json", ".riv", ".mp4")


def decode_manifest(data: bytes):
    """解码 Flutter StandardMessageCodec，返回 {资源键: [变体...]}。"""
    pos = 0

    def size():
        nonlocal pos
        b = data[pos]
        pos += 1
        if b < 254:
            return b
        if b == 254:
            v = struct.unpack_from("<H", data, pos)[0]
            pos += 2
        else:
            v = struct.unpack_from("<I", data, pos)[0]
            pos += 4
        return v

    def val():
        nonlocal pos
        t = data[pos]
        pos += 1
        if t == 0:
            return None
        if t in (1, 2):
            return t == 1
        if t == 3:
            v = struct.unpack_from("<i", data, pos)[0]
            pos += 4
            return v
        if t == 4:
            v = struct.unpack_from("<q", data, pos)[0]
            pos += 8
            return v
        if t == 6:
            pos += (8 - pos % 8) % 8
            v = struct.unpack_from("<d", data, pos)[0]
            pos += 8
            return v
        if t == 7:
            n = size()
            s = data[pos:pos + n].decode("utf-8")
            pos += n
            return s
        if t == 12:
            return [val() for _ in range(size())]
        if t == 13:
            return {val(): val() for _ in range(size())}
        raise ValueError(f"未知编码类型 {t}")

    return val()


def declared(web: Path):
    """返回 [(资源键, 请求路径)]。变体（如 2.0x 图）也各请求一次。"""
    out = []
    m = decode_manifest((web / "assets" / "AssetManifest.bin").read_bytes())
    for key, variants in m.items():
        asks = {key}
        for v in variants or []:
            if isinstance(v, dict) and v.get("asset"):
                asks.add(v["asset"])
        for a in sorted(asks):
            out.append((key, "/assets/" + a))
    fm = web / "assets" / "FontManifest.json"
    if fm.exists():
        for fam in json.loads(fm.read_text(encoding="utf-8")):
            for f in fam.get("fonts", []):
                out.append((f"font:{fam.get('family')}", "/assets/" + f["asset"]))
    return out


def serve(web: Path):
    class H(http.server.SimpleHTTPRequestHandler):
        def log_message(self, *a):
            pass

    srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(H, directory=str(web)))
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    return srv


def status(base, path):
    try:
        with urllib.request.urlopen(base + urllib.parse.quote(path), timeout=20) as r:
            r.read(1)
            return r.status
    except urllib.error.HTTPError as e:
        return e.code
    except Exception:
        return 0


def load_allow(p: Path):
    allow = {}
    if p and p.exists():
        for n, line in enumerate(p.read_text(encoding="utf-8").splitlines(), 1):
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            key, _, why = line.partition("#")
            if not why.strip():
                raise SystemExit(f"放行清单第 {n} 行缺少理由：{line}")
            allow[key.strip()] = why.strip()
    return allow


def bare_risks(root: Path, keys):
    """裸路径媒体字面量在 manifest 里只有带包前缀版本 → 浏览器按裸路径请求会 404。"""
    keyset = set(keys)
    lit = re.compile(r"""['"]((?:assets/)?[\w\-./]+(?:%s))['"]""" % "|".join(re.escape(e) for e in MEDIA))
    res = []
    dirs = [root / "apps" / s / "lib" for s in SUBJECTS] + [root / "packages" / "shared" / "lib"]
    for d in dirs:
        for f in sorted(d.rglob("*.dart")) if d.exists() else []:
            for n, line in enumerate(f.read_text(encoding="utf-8").splitlines(), 1):
                for m in lit.finditer(line):
                    s = m.group(1)
                    cand = s if s.startswith("assets/") else "assets/" + s
                    if s in keyset or cand in keyset or s.startswith("packages/"):
                        continue
                    if any(k.endswith("/" + cand) and k.startswith("packages/") for k in keyset):
                        res.append((f.relative_to(root).as_posix(), n, s))
    return res


def main(argv):
    args = argv[1:]
    allow_path = ROOT / "scripts/web/asset_404_allowlist.txt"
    if "--allowlist" in args:
        i = args.index("--allowlist")
        allow_path = Path(args[i + 1])
        del args[i:i + 2]
    web = Path(args[0]) if args else ROOT / "apps/hub/build/web"
    if not (web / "assets" / "AssetManifest.bin").exists():
        print(f"缺少 {web}/assets/AssetManifest.bin：请先构建 hub", file=sys.stderr)
        return 2
    allow = load_allow(allow_path)
    items = declared(web)
    srv = serve(web)
    base = f"http://127.0.0.1:{srv.server_address[1]}"
    bad, allowed = [], []
    for key, path in items:
        st = status(base, path)
        if st != 200:
            (allowed if key in allow else bad).append((key, path, st))
    srv.shutdown()
    print(f"共请求 {len(items)} 个声明资源（来自 AssetManifest 与 FontManifest）")
    for key, path, st in allowed:
        print(f"放行 {key} → {path} [{st}]：{allow[key]}")
    for key, path, st in bad:
        print(f"404清单 资源键={key} 请求URL={path} 状态={st} 触发=构建声明（静态请求）")
    risks = bare_risks(ROOT, [k for k, _ in items])
    for f, n, s in risks:
        print(f"提示 {f}:{n} 裸路径 {s} 在 hub 里只有带包前缀的版本，Web 上按裸路径请求会 404")
    if bad:
        print(f"资源 404 检查未通过：{len(bad)} 项")
        return 1
    print("资源 404 检查通过")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
