"""生成语文 kp-idmap（CH-240）：docs/data/chinese-g3a-kp-idmap.json 与 apps/chinese/assets/tongbian/g3a/kp-idmap.json（逐字节一致）。

mapId 规则见 scripts/kpmap/chinese_kp.py。serviceId：chinese.g3.v1.uNN.kNNN，在该单元已用的最大 k 序号之后续编，不占旧号
（旧号见 apps/chinese 与 docs/data 里已出现的 chinese.g3.v1.uNN.kNNN）。映射已存在时保留原 serviceId，只给新点续编。
用法：python3 -I apps/chinese/tool/gen_kp_idmap.py（仓库根目录）
"""
import glob
import json
import pathlib
import re
import sys

repo = pathlib.Path(__file__).resolve().parent.parent.parent.parent
sys.path.insert(0, str(repo / "scripts/kpmap"))
import chinese_kp  # noqa: E402

out = repo / "docs/data/chinese-g3a-kp-idmap.json"
used = {}
for f in glob.glob(str(repo / "apps/chinese/assets/**/*.json"), recursive=True) + glob.glob(str(repo / "docs/data/chinese*.json")):
    if f.endswith("kp-idmap.json"):
        continue
    for m in re.finditer(r"chinese\.g3\.v1\.u(\d\d)\.k(\d+)", open(f, encoding="utf-8").read()):
        u, k = int(m.group(1)), int(m.group(2))
        used[u] = max(used.get(u, 0), k)
old = {}
if out.exists():
    for e in json.load(open(out, encoding="utf-8"))["map"]:
        old[e["mapId"]] = e["serviceId"]
        u = int(e["serviceId"].split(".")[3][1:]); used[u] = max(used.get(u, 0), int(e["serviceId"].split(".")[4][1:]))
nxt = dict(used)
rows = []
for mid, unit, cls in chinese_kp.points(repo):
    if mid in old:
        sid = old[mid]
    else:
        nxt[unit] = nxt.get(unit, 0) + 1
        sid = "chinese.g3.v1.u%02d.k%03d" % (unit, nxt[unit])
    rows.append({"mapId": mid, "serviceId": sid, "class": cls})
text = json.dumps({"subject": "chinese", "edition": "tongbian-g3a", "map": rows}, ensure_ascii=False, indent=1) + "\n"
out.write_text(text, encoding="utf-8")
rt = repo / "apps/chinese/assets/tongbian/g3a/kp-idmap.json"

rt.write_text(text, encoding="utf-8")
print(len(rows), "条")
