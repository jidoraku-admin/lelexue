#!/usr/bin/env python3
"""CH-50-d：核对第 4–10 章剧情正文用字、配音清单与正文一致。用法：python3 apps/chinese/tool/verify_story_units2_8.py"""
import json
import re
import sys

story = json.load(open("docs/data/chinese-story-units2-8.json", encoding="utf-8"))
man = json.load(open("docs/data/chinese-story-units2-8-voice-manifest.json", encoding="utf-8"))
lists = json.load(open("docs/data/chinese-g3a-char-lists.json", encoding="utf-8"))
allowed = set(lists["shiziBiao_p109_p111"] + lists["xiezibiao_p112_p113"])
errs = []
assert [c["chapter"] for c in story["chapters"]] == list(range(4, 11))
assert [c["unit"] for c in story["chapters"]] == list(range(2, 9))
for ch, m in zip(story["chapters"], man["chapters"]):
    n = ch["chapter"]
    if len(ch["lines"]) != 8 or len(m["lines"]) != 8:
        errs.append(f"ch{n} 行数不是 8")
    if len(ch["exempt"]) > 5:
        errs.append(f"ch{n} 豁免超过 5 项")
    for e in ch["exempt"]:
        if e != "{玩家}" and all(c in allowed for c in e):
            errs.append(f"ch{n} 豁免 {e} 全部在字表内，无需豁免")
    for i, (l, v) in enumerate(zip(ch["lines"], m["lines"])):
        t = l
        for e in ch["exempt"]:
            t = t.replace(e, "")
        t = re.sub(r"[，。！？：；、“”\s]", "", t)
        bad = sorted({c for c in t if c not in allowed})
        if bad:
            errs.append(f"ch{n} 行{i+1} 字表外：{''.join(bad)}")
        if v["text"] != l.replace("{玩家}", "小朋友"):
            errs.append(f"ch{n} 行{i+1} 配音与正文不一致")
        if v["id"] != f"ch{n}-{i+1:02d}" or v["file"] != v["id"] + ".wav":
            errs.append(f"ch{n} 行{i+1} id/file 不规范")
if errs:
    print("\n".join(errs))
    sys.exit(1)
print("OK：7 章 × 8 行，用字与配音清单核对通过")
