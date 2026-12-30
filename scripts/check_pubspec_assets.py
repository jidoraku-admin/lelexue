#!/usr/bin/env python3
"""检查：各包 assets/ 下有文件的目录，必须在 pubspec.yaml 的 flutter.assets 里登记（目录登记不递归，子目录要单独写）。

背景：英语 assets/audio/slow/（419 个慢速音）没登记，线上请求 404，慢读全部没声音。
用法：check_pubspec_assets.py [包目录 ...]   不给参数时检查 apps/* 与 packages/*。
有漏登记时列出并以退出码 1 结束。fonts 用 flutter.fonts 登记，不在此检查范围内（按 family 里的 asset 路径核对）。
"""
import glob
import os
import sys

import yaml


def registered(y):
    ents = (y.get("flutter") or {}).get("assets") or []
    out = []
    for e in ents:
        out.append(e if isinstance(e, str) else e.get("path", ""))
    fonts = []
    for fam in (y.get("flutter") or {}).get("fonts") or []:
        for f in fam.get("fonts", []):
            fonts.append(f.get("asset", ""))
    return out, fonts


def check(pkg):
    p = os.path.join(pkg, "pubspec.yaml")
    if not os.path.exists(p) or not os.path.isdir(os.path.join(pkg, "assets")):
        return []
    ents, fonts = registered(yaml.safe_load(open(p, encoding="utf-8")))
    dirs = {e for e in ents if e.endswith("/")}
    files = set(ents) | set(fonts)
    bad = []
    for root, _, fs in os.walk(os.path.join(pkg, "assets")):
        rel = os.path.relpath(root, pkg).replace(os.sep, "/") + "/"
        for f in fs:
            if f.startswith(".") or f.endswith((".md", ".txt")):
                continue
            if rel in dirs or rel + f in files:
                continue
            bad.append(rel)
            break
    return sorted(set(bad))


def main():
    pkgs = sys.argv[1:] or sorted(glob.glob("apps/*") + glob.glob("packages/*"))
    fail = False
    for pkg in pkgs:
        for d in check(pkg):
            print(f"漏登记：{pkg}/{d}（目录下有文件，但 pubspec.yaml 的 assets 没写这个目录）")
            fail = True
    if not fail:
        print("OK：所有 assets 目录都已在 pubspec 登记")
    sys.exit(1 if fail else 0)


if __name__ == "__main__":
    main()
