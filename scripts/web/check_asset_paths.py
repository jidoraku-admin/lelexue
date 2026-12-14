#!/usr/bin/env python3
"""检查 hub 契约 6.2 第 5 条：学科以包依赖接入 hub 时，资源一律用 packages/<包名>/ 路径。

规则：apps/<学科>/lib 下，把以 assets/ 开头的字面量直接传给
rootBundle.load*/Image.asset/AssetImage 视为违规（应经带 packages/<包名>/ 前缀的辅助函数）。
用法：check_asset_paths.py [仓库根]；退出码 0 通过，1 有违规。
"""
import re
import sys
from pathlib import Path

SUBJECTS = ("english", "math", "chinese", "physics", "chemistry")
PATTERN = re.compile(
    r"(rootBundle\.(?:loadString|load|loadStructuredData)|Image\.asset|AssetImage)"
    r"\(\s*r?['\"]assets/"
)


def scan(root: Path):
    bad = []
    for s in SUBJECTS:
        for f in sorted((root / "apps" / s / "lib").rglob("*.dart")):
            for n, line in enumerate(f.read_text(encoding="utf-8").splitlines(), 1):
                if PATTERN.search(line):
                    bad.append((f.relative_to(root).as_posix(), n, line.strip()))
    return bad


def main(argv):
    root = Path(argv[1]) if len(argv) > 1 else Path(__file__).resolve().parents[2]
    bad = scan(root)
    for f, n, line in bad:
        print(f"失败 {f}:{n}：资源应使用 packages/<包名>/ 路径：{line}")
    if bad:
        print("资源路径契约检查未通过")
        return 1
    print("资源路径契约检查通过")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
