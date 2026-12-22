#!/usr/bin/env python3
"""扫描 Web 构建产物里的外链（S-68-f，Refs #3293）。

用法：scripts/web/check_external_requests.py <构建产物目录> [--list]

规则：
- 文档/注释类地址（flutter.dev、github.com、mozilla.org 等）不会发请求，只列出。
- www.gstatic.com/flutter-canvaskit 仅当 flutter_bootstrap.js 含 "useLocalCanvasKit":true 时可接受（死分支）。
- fonts.gstatic.com/s/ 是引擎回退字体基址，仅在子集字体缺字时请求，登记为已知边界。
- 其余任何外链、任何 index.html 里的外部 script/link/img 引用，一律失败。
- FontManifest.json 必须登记 NotoSansSC；canvaskit/ 目录必须存在。
退出码：0 通过，1 有未登记外链或自托管缺失。
"""
import json
import re
import sys
from pathlib import Path

URL_RE = re.compile(r"https?://[A-Za-z0-9._~/-]+")
EXTS = {".html", ".js", ".json", ".css", ".mjs"}

DOC_HOSTS = (
    "docs.flutter.dev", "api.flutter.dev", "flutter.dev", "github.com",
    "developer.mozilla.org", "web.dev", "wicg.github.io", "pub.dev",
)
CANVASKIT = "https://www.gstatic.com/flutter-canvaskit"
FONT_FALLBACK = "https://fonts.gstatic.com/s/"
EXTERNAL_TAG_RE = re.compile(
    r"""<(?:script|link|img|iframe|source)\b[^>]*\b(?:src|href)\s*=\s*["']\s*(?:https?:)?//""",
    re.I,
)


def host(url: str) -> str:
    return url.split("/")[2]


def scan(root: Path):
    """返回 (urls: {url: {文件}}, problems: [str])。"""
    urls: dict[str, set[str]] = {}
    problems: list[str] = []
    if not root.is_dir():
        return urls, [f"目录不存在：{root}"]
    for p in sorted(root.rglob("*")):
        if not p.is_file() or p.suffix not in EXTS:
            continue
        text = p.read_text(encoding="utf-8", errors="ignore")
        for u in URL_RE.findall(text):
            urls.setdefault(u, set()).add(str(p.relative_to(root)))
        if p.name == "index.html" and EXTERNAL_TAG_RE.search(text):
            problems.append(f"{p.relative_to(root)}：含外部 script/link/img 引用")

    bootstrap = root / "flutter_bootstrap.js"
    local_ck = bootstrap.exists() and '"useLocalCanvasKit":true' in bootstrap.read_text(
        encoding="utf-8", errors="ignore")
    for u, files in urls.items():
        if host(u) in DOC_HOSTS:
            continue
        if u.startswith(CANVASKIT):
            if not local_ck:
                problems.append(f"{u}：未启用 useLocalCanvasKit，会请求 Google CDN（{sorted(files)}）")
            continue
        if u.startswith(FONT_FALLBACK):
            continue
        problems.append(f"{u}：未登记外链（{sorted(files)}）")

    if not (root / "canvaskit").is_dir():
        problems.append("缺少 canvaskit/ 目录：CanvasKit 未随站点发布")
    fm = root / "assets" / "FontManifest.json"
    if not fm.exists() or "NotoSansSC" not in fm.read_text(encoding="utf-8", errors="ignore"):
        problems.append("assets/FontManifest.json 未登记 NotoSansSC：中文字体未打包")
    else:
        json.loads(fm.read_text(encoding="utf-8"))
    return urls, problems


def classify(u: str) -> str:
    if host(u) in DOC_HOSTS:
        return "文档/注释（不发请求）"
    if u.startswith(CANVASKIT):
        return "引导脚本死分支（useLocalCanvasKit=true 时不走）"
    if u.startswith(FONT_FALLBACK):
        return "引擎回退字体基址（仅子集缺字时请求，已知边界）"
    return "未登记"


def main(argv):
    args = [a for a in argv[1:] if not a.startswith("--")]
    if len(args) != 1:
        print(__doc__)
        return 2
    urls, problems = scan(Path(args[0]))
    for u in sorted(urls):
        print(f"{classify(u)}\t{u}\t{','.join(sorted(urls[u]))}")
    if problems:
        print("\n失败：")
        for p in problems:
            print(" -", p)
        return 1
    print("\n通过：无未登记外链，CanvasKit 与中文字体均随站点自托管。")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
