#!/usr/bin/env python3
"""入口脚本文件名带内容指纹（S-81-p）的参考实现与自检。

deploy/jidoraku02/build-web.ps1 的 Set-EntryFingerprint 做同样的事（部署机不一定有 python，所以那边用
PowerShell 写）；本脚本用来在云端容器对真实 Flutter web 构建产物验证这套改名与引用替换，并检查产物：

  python3 scripts/web/fingerprint_entry.py apply <build/web>   # 改名并改写引用（原地）
  python3 scripts/web/fingerprint_entry.py check <dist目录>    # 只检查：引用的带指纹文件都在、旧名不在

为什么：Cloudflare 对 .js 下发 4 小时浏览器缓存，发布后约 20 秒内边缘节点还会把旧内容回在
「?v=新版本号」的地址下，浏览器把旧代码缓存在新地址里，整页跑旧版。文件名带指纹后，新页面引用的名字
在旧版里不存在（边缘没同步时是 404，不会是旧内容）。
"""
import hashlib
import re
import sys
from pathlib import Path

STEPS = [
    # (无指纹文件名前缀, 引用它的文件, 旧引用, 新引用模板)
    ("main.dart", "flutter_bootstrap.js", '"mainJsPath":"main.dart.js"', '"mainJsPath":"main.dart.{0}.js"'),
    ("flutter_bootstrap", "index.html", 'src="flutter_bootstrap.js"', 'src="flutter_bootstrap.{0}.js"'),
]


def apply(d: Path) -> None:
    # 顺序固定：先给 main.dart.js 定名并写进 flutter_bootstrap.js，再给改好的 flutter_bootstrap.js 定名并写进 index.html。
    for name, ref, old, new in STEPS:
        src = d / f"{name}.js"
        if not src.exists():
            raise SystemExit(f"{src} 不存在，无法加指纹")
        h = hashlib.sha256(src.read_bytes()).hexdigest()[:12]
        ref_file = d / ref
        text = ref_file.read_text(encoding="utf-8")
        if old not in text:
            raise SystemExit(f"{ref_file} 中没有 {old}，无法加指纹")
        ref_file.write_text(text.replace(old, new.format(h)), encoding="utf-8")
        src.rename(d / f"{name}.{h}.js")


def check(d: Path) -> list[str]:
    errs: list[str] = []
    idx = d / "index.html"
    if not idx.exists():
        return [f"{idx} 不存在"]
    m = re.search(r'src="flutter_bootstrap\.([0-9a-f]{12})\.js"', idx.read_text(encoding="utf-8"))
    if not m:
        return [f"{idx} 没有带指纹的 flutter_bootstrap 引用"]
    boot = d / f"flutter_bootstrap.{m.group(1)}.js"
    if not boot.exists():
        return [f"缺少 {boot.name}"]
    m2 = re.search(r'"mainJsPath":"main\.dart\.([0-9a-f]{12})\.js"', boot.read_text(encoding="utf-8"))
    if not m2:
        return [f"{boot.name} 没有带指纹的 mainJsPath"]
    if not (d / f"main.dart.{m2.group(1)}.js").exists():
        errs.append(f"缺少 main.dart.{m2.group(1)}.js")
    for old in ("main.dart.js", "flutter_bootstrap.js"):
        if (d / old).exists():
            errs.append(f"仍有无指纹的 {old}")
    # 指纹必须是内容的哈希：内容变了名字就得变。
    for name, h in (("flutter_bootstrap", m.group(1)), ("main.dart", m2.group(1))):
        f = d / f"{name}.{h}.js"
        if not f.exists():
            continue
        real = hashlib.sha256(f.read_bytes()).hexdigest()[:12]
        if real != h:
            errs.append(f"{name}.{h}.js 的指纹与内容不符（内容哈希 {real}）")
    return errs


def main(argv: list[str]) -> int:
    if len(argv) != 3 or argv[1] not in ("apply", "check"):
        print(__doc__)
        return 2
    d = Path(argv[2])
    if argv[1] == "apply":
        apply(d)
    errs = check(d)
    for e in errs:
        print("失败：" + e)
    if not errs:
        print("入口指纹检查通过")
    return 1 if errs else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
