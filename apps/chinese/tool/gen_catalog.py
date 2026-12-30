#!/usr/bin/env python3
"""由 toc.json 生成契约（S-54-a 1.4）要求的 catalog.json。

用法：python3 tool/gen_catalog.py <版本> <册>    例：tongbian g3a
toc.json 仍是语文运行时读的目录；catalog.json 供契约检查与 hub 使用，二者由测试保持一致。
"""
import json
import sys
from pathlib import Path

CN = ["", "一", "二", "三", "四", "五", "六", "七", "八", "九"]


def cn(n: int) -> str:
    if n < 10:
        return CN[n]
    t, o = divmod(n, 10)
    return ("" if t == 1 else CN[t]) + "十" + CN[o]


def build(vol_dir: Path) -> dict:
    toc = json.loads((vol_dir / "toc.json").read_text(encoding="utf-8"))
    units = []
    for u in toc["units"]:
        lessons = [
            {"code": f"l{i:02d}", "title": l["title"]}
            for i, l in enumerate(u["lessons"], 1)
        ]
        units.append(
            {"code": f"u{u['unit']:02d}", "title": f"第{cn(u['unit'])}单元", "lessons": lessons}
        )
    files = {}
    if (vol_dir / "chinese-knowledge-points.json").is_file():
        files["knowledge"] = "chinese-knowledge-points.json"
    return {
        "schema": 1,
        "edition": toc["edition"],
        "volume": toc["volume"],
        "units": units,
        "files": files,
    }


if __name__ == "__main__":
    ed, vol = sys.argv[1], sys.argv[2]
    d = Path(__file__).resolve().parent.parent / "assets" / ed / vol
    out = build(d)
    (d / "catalog.json").write_text(
        json.dumps(out, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print("写入", d / "catalog.json")
