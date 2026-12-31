#!/usr/bin/env python3
"""由 docs/planning/textbook-alignment/chemistry.md 第一节生成 docs/data/chemistry-g9a-kp-map.json（C-IN-41）。
页码为教材印刷页码。product 为各形式覆盖标记，具体产品内容 id 随后续泳道补全。"""
import json
import re
import sys
from pathlib import Path

SP = "　"
DOT = "·"
root = Path(__file__).resolve().parents[2]
src = (root / "docs/planning/textbook-alignment/chemistry.md").read_text(encoding="utf-8")
sec = src.split("# 一 教材知识点清单", 1)[1].split("# 二 产品内容清单", 1)[0]
lessons, cur, n = [], None, 0
for line in sec.splitlines():
    m = re.match(r"^### (.+?)（P(\d+)[–-](\d+)）", line)
    if m:
        cur = {"title": m.group(1), "pages": [int(m.group(2)), int(m.group(3))], "kps": []}
        lessons.append(cur)
        continue
    m = re.match(r"^- P([\d\-]+) (.+?)" + SP + r"`([LQGA" + DOT + r"]{4})`", line)
    if m and cur is not None:
        n += 1
        p = [int(x) for x in m.group(1).split("-")]
        cur["kps"].append({
            "id": "KP-%03d" % n,
            "page": p[0] if len(p) == 1 else p,
            "text": m.group(2),
            "product": {k: (c != DOT) for k, c in zip(["learn", "quiz", "game", "explain"], m.group(3))},
            "content_ids": [],
        })
experiments = []
for l in lessons:
    for k in l["kps"]:
        names = re.findall(r"实验活动\d|实验\d-\d", k["text"])
        if not names and k["text"].startswith("探究"):
            names = ["探究"]
        for nm in names:
            experiments.append({"kp": k["id"], "lesson": l["title"], "name": nm})
out = {
    "textbook": "人教版九年级化学上册",
    "page_note": "教材印刷页码；阅读器页码=印刷页码+7",
    "source": "docs/planning/textbook-alignment/chemistry.md",
    "kp_count": n,
    "experiments": experiments,
    "lessons": lessons,
}
target = root / "docs/data/chemistry-g9a-kp-map.json"


def lost_by_overwrite(old, new):
    """现有文件里脚本不会生成的东西：多出的顶层字段、知识点或知识点字段。有就返回说明列表。"""
    why = []
    extra = sorted(set(old) - set(new))
    if extra:
        why.append("顶层字段（脚本不生成）：" + "、".join(extra))
    old_kps = {k["id"]: k for l in old.get("lessons", []) for k in l.get("kps", [])}
    new_kps = {k["id"]: k for l in new.get("lessons", []) for k in l.get("kps", [])}
    gone = sorted(set(old_kps) - set(new_kps))
    if gone:
        why.append("现有文件里有、生成结果没有的知识点 %d 个（如 %s）" % (len(gone), "、".join(gone[:3])))
    fields = sorted({f for i, k in old_kps.items() if i in new_kps for f in set(k) - set(new_kps[i])})
    if fields:
        why.append("知识点上的后加字段：" + "、".join(fields))
    return why


if target.exists() and "--force" not in sys.argv:
    why = lost_by_overwrite(json.loads(target.read_text(encoding="utf-8")), out)
    if why:
        print("拒绝覆盖 " + str(target.relative_to(root)) + "：现有文件在生成后被补过内容，重新生成会丢失：", file=sys.stderr)
        for w in why:
            print("  - " + w, file=sys.stderr)
        print("确需覆盖请加参数 --force（先确认丢失的内容已迁走或不再需要）。", file=sys.stderr)
        sys.exit(1)
target.write_text(json.dumps(out, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(n, "kps", len(lessons), "lessons", len(experiments), "experiments")
