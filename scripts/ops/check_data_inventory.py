#!/usr/bin/env python3
"""校验 docs/architecture/shared/data-inventory.md 第 1 节与迁移文件逐表对得上（S-74-a）。

迁移里出现的表清单里没有、或清单里有而迁移里没有，都报错（退出码 1）。
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
INVENTORY = ROOT / "docs/architecture/shared/data-inventory.md"
MIGRATIONS = sorted((ROOT / "services").glob("*/src/main/resources/db/migration/*.sql"))
CREATE = re.compile(r"CREATE\s+TABLE(?:\s+IF\s+NOT\s+EXISTS)?\s+`?([A-Za-z0-9_]+)`?", re.I)


def migration_tables(files):
    found = {}
    for f in files:
        for name in CREATE.findall(f.read_text(encoding="utf-8")):
            found[name.lower()] = f.name
    return found


def inventory_tables(text):
    m = re.search(r"<!-- inventory:tables -->(.*?)<!-- /inventory:tables -->", text, re.S)
    if not m:
        raise ValueError("清单缺少 inventory:tables 区块")
    names = {}
    for line in m.group(1).splitlines():
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) >= 7 and re.fullmatch(r"[a-z0-9_]+", cells[0]):
            names[cells[0]] = cells
    return names


def check(inv_text, files):
    inv = inventory_tables(inv_text)
    mig = migration_tables(files)
    errors = []
    for t, f in sorted(mig.items()):
        if t not in inv:
            errors.append(f"迁移 {f} 建的表 {t} 不在 data-inventory.md 第 1 节")
    for t in sorted(inv):
        if t not in mig:
            errors.append(f"清单里的表 {t} 在迁移文件中找不到")
    for t, cells in inv.items():
        if not cells[3] or not cells[4] or cells[5] not in ("是", "否") or not cells[6]:
            errors.append(f"表 {t} 的内容、用途、个人信息或保留期配置项未填")
    return errors


def main():
    errors = check(INVENTORY.read_text(encoding="utf-8"), MIGRATIONS)
    for e in errors:
        print("ERROR:", e)
    if errors:
        return 1
    print(f"OK：{len(migration_tables(MIGRATIONS))} 张表与清单逐表对得上")
    return 0


if __name__ == "__main__":
    sys.exit(main())
