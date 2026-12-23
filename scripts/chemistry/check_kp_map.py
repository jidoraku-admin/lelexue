#!/usr/bin/env python3
"""C-IN-41 校验：kp-map 结构；产品里引用的实验编号必须是教材存在的编号。
--strict 时警告也算失败（缺口待 C-IN-42~46 补齐后开启）。"""
import json
import re
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[2]
kp = json.loads((root / "docs/data/chemistry-g9a-kp-map.json").read_text(encoding="utf-8"))
# 待补缺口只许减少：C-IN-55 补齐 KP-127 练、KP-177 学后从这里删除
PENDING = {"KP-127", "KP-177"}
errors, warns = [], []
ids = set()
for l in kp["lessons"]:
    for k in l["kps"]:
        if k["id"] in ids:
            errors.append("重复 id " + k["id"])
        ids.add(k["id"])
        pr = k["product"]
        if not (pr["learn"] and pr["quiz"]):
            # C-IN-57 硬校验：每点 ≥1 学＋≥2 题；只允许 PENDING 登记的待补点
            (warns if k["id"] in PENDING else errors).append(
                "%s %s P%s 缺学页或题库" % (k["id"], l["title"], k["page"]))
if kp["kp_count"] != len(ids):
    errors.append("kp_count 与实际不符")
tb_nums = {e["name"].replace("实验", "") for e in kp["experiments"] if re.match(r"实验\d-\d", e["name"])}
bad = {"2-6", "3-4", "7-6"}
if bad & tb_nums:
    errors.append("kp-map 含教材不存在的实验号")
pat = re.compile(r"实验\s?(\d-\d)|实验活动\s?7-1")
for f in sorted((root / "apps/chemistry/assets/rj/g9a").rglob("*.json")):
    t = f.read_text(encoding="utf-8")
    for m in pat.finditer(t):
        s = m.group(0).replace(" ", "")
        if s == "实验活动7-1" or m.group(1) in bad:
            warns.append("%s 引用教材不存在的 %s（C-IN-43 处理）" % (f.name, s))
# 玩法与题的 source 里出现的实验编号必须是教材存在的编号（C-IN-41）
tb_all = {e["name"] for e in kp["experiments"]}
src_pat = re.compile(r"实验活动\s?\d|实验\s?\d-\d")


def walk(o, fname):
    if isinstance(o, dict):
        for k, v in o.items():
            if k == "source" and isinstance(v, str):
                for m in src_pat.findall(v):
                    if m.replace(" ", "") not in tb_all:
                        errors.append("%s 的 source 引用教材没有的 %s" % (fname, m))
            walk(v, fname)
    elif isinstance(o, list):
        for x in o:
            walk(x, fname)


for f in sorted((root / "apps/chemistry/assets/rj/g9a").rglob("*.json")):
    walk(json.loads(f.read_text(encoding="utf-8")), f.name)
for w in warns:
    print("WARN", w)
for e in errors:
    print("ERROR", e)
print("kp=%d 警告=%d 错误=%d" % (len(ids), len(warns), len(errors)))
sys.exit(1 if errors or (warns and "--strict" in sys.argv) else 0)
