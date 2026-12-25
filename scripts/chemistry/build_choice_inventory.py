#!/usr/bin/env python3
"""C-IN-90 ①：清点化学全部三选一题，生成 docs/data/chemistry-choice-inventory.json/.md。
分类：kp-map 中该题所属知识点 product.game 全为 true → 已有操作式覆盖；否则 → 需换。
用法：python3 scripts/chemistry/build_choice_inventory.py [--check]"""
import json
import sys
from collections import defaultdict
from pathlib import Path

root = Path(__file__).resolve().parents[2]
data = root / "apps/chemistry/assets/rj/g9a/data"
kp = json.loads((root / "docs/data/chemistry-g9a-kp-map.json").read_text(encoding="utf-8"))
q2kp = {}
kpinfo = {}
for l in kp["lessons"]:
    for k in l["kps"]:
        kpinfo[k["id"]] = k
        for c in k["content_ids"]:
            if c.startswith("quiz:"):
                q2kp.setdefault(c[5:], []).append(k["id"])

extra = json.loads((root / "docs/data/chemistry-choice-coverage.json").read_text(encoding="utf-8"))["kpCoverage"]
rows = []


def add(qid, src, lesson, kpid, prompt, n):
    ids = q2kp.get(qid, [])
    covered = bool(ids) and all(kpinfo[i]["product"]["game"] or i in extra for i in ids)
    rows.append({"id": qid, "source": src, "lesson": lesson, "knowledgePointId": kpid,
                 "kpMap": ids, "optionCount": n, "prompt": prompt[:40],
                 "status": "已有操作式覆盖" if covered else "需换"})


lq = json.loads((data / "chemistry_lesson_questions.json").read_text(encoding="utf-8"))
for q in lq["questions"]:
    add(q["id"], "chemistry_lesson_questions.json", q["lesson"], q["knowledgePointId"], q["prompt"], len(q["options"]))
for f in sorted(data.glob("chemistry_unit*_questions.json")) + sorted(data.glob("chemistry_unit2_e*_questions.json")):
    d = json.loads(f.read_text(encoding="utf-8"))
    if not isinstance(d, dict) or "sets" not in d:
        continue
    for s in d["sets"]:
        for q in s["questions"]:
            add(q["id"], f.name + "#" + s["set"], "单元题组 " + s["set"], q.get("knowledgePointId", ""), q["prompt"], len(q["options"]))
seen, uniq = set(), []
for r in rows:
    if (r["id"], r["source"]) not in seen:
        seen.add((r["id"], r["source"]))
        uniq.append(r)
rows = uniq
need = sum(r["status"] == "需换" for r in rows)
out = {"note": "C-IN-90 清点；由 scripts/chemistry/build_choice_inventory.py 生成，勿手改",
       "total": len(rows), "needReplace": need, "rows": rows}
text = json.dumps(out, ensure_ascii=False, indent=1) + "\n"
p = root / "docs/data/chemistry-choice-inventory.json"
if "--check" in sys.argv:
    sys.exit(0 if p.read_text(encoding="utf-8") == text else 1)
p.write_text(text, encoding="utf-8")
g = defaultdict(lambda: defaultdict(list))
for r in rows:
    g[r["lesson"]][r["knowledgePointId"] or "（无）"].append(r)
md = ["# 化学三选一题清点（C-IN-90 ①）", "",
      "生成：`python3 scripts/chemistry/build_choice_inventory.py`；明细见 chemistry-choice-inventory.json。",
      "总题数 %d，需换 %d，已有操作式覆盖 %d。" % (len(rows), need, len(rows) - need), "",
      "| 课/题组 | 知识点 | 题数 | 需换 | 已覆盖 |", "| --- | --- | --- | --- | --- |"]
for lesson in sorted(g):
    for k in sorted(g[lesson]):
        rs = g[lesson][k]
        n = sum(r["status"] == "需换" for r in rs)
        md.append("| %s | %s | %d | %d | %d |" % (lesson, k, len(rs), n, len(rs) - n))
(root / "docs/data/chemistry-choice-inventory.md").write_text("\n".join(md) + "\n", encoding="utf-8")
print(len(rows), need)
