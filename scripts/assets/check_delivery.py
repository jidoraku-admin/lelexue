#!/usr/bin/env python3
"""AI 素材交付检查（WBS S-41-a，asset-production-pipeline.md 第 4、5 节）。

用法：python3 scripts/assets/check_delivery.py [素材目录 ...]
默认检查 apps/*/assets/art 与 apps/*/assets/voice。规则：
  1. 含素材文件的目录，自身或上级（到被检查根目录为止）须有 SOURCES.md（0048）。
  2. 文件名只用小写英文、数字、连字符、下划线（第 5 节第 3 条）。
  3. 静态图（svg、webp、png、jpg）单张不超过 150 KB。
退出码：有违规为 1。
"""
import re
import sys
from pathlib import Path

MEDIA = {".svg", ".webp", ".png", ".jpg", ".mp3", ".wav", ".ogg", ".m4a", ".json", ".riv"}
IMAGES = {".svg", ".webp", ".png", ".jpg"}
MAX_IMAGE = 150 * 1024
NAME_OK = re.compile(r"^[a-z0-9][a-z0-9_-]*$")


def has_sources(d: Path, top: Path) -> bool:
    while True:
        if (d / "SOURCES.md").is_file():
            return True
        if d == top or d.parent == d:
            return False
        d = d.parent


def check(top: Path) -> list[str]:
    errs = []
    for f in sorted(top.rglob("*")):
        if not f.is_file() or f.suffix.lower() not in MEDIA:
            continue
        if not has_sources(f.parent, top):
            errs.append(f"{f}: 缺 SOURCES.md（0048）")
        if not NAME_OK.match(f.stem):
            errs.append(f"{f}: 文件名须为小写英文、数字、连字符、下划线")
        if f.suffix.lower() in IMAGES and f.stat().st_size > MAX_IMAGE:
            errs.append(f"{f}: 静态图超过 150 KB")
    return errs


def default_roots() -> list[Path]:
    roots = []
    for sub in ("art", "voice"):
        roots += sorted(Path("apps").glob("*/assets/" + sub))
    return roots


def main(argv: list[str]) -> int:
    roots = [Path(a) for a in argv] if argv else default_roots()
    errs = [e for r in roots if r.is_dir() for e in check(r)]
    for e in errs:
        print(e)
    print(f"检查 {len(roots)} 个目录，违规 {len(errs)} 条")
    return 1 if errs else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
