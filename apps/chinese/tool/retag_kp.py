"""题库按服务端细码重标（语文，协调者 12-30）：给每道练习题加 `knowledgePoints: [chinese.g3.v1.uNN.kNNN]`，
编码取自 docs/data/chinese-g3a-kp-idmap.json（CH-240）。只加字段，不改题面与旧的逐题进度映射
（chinese-knowledge-points.json 不动，运行时进度口径不变）；wordchain 题原有的粗编码 k021 等换成细编码。

对应规则（每题只挂一个点）：
- 配对、卡牌、找字、偏旁（字音字形）→ 本课 pinyin；句中用词 → 本课 word；举一反三 → 本课 sentence；词语接龙 → 本课 word。
- 单元短文阅读 → 本单元 element（语文要素）；文字找茬、园地、识字加油站、字词练习组 → 本单元 extend。
- 课后题要点：卡片对到课后点 acK（先按 kp-map 的 productIds 里的 cardK，其次按位置，再退回本课第 1 点）。
- 习作、口语交际、快乐读书吧、古诗组 → 单元级 composition / speak / reading / poem。
文件名兼容统一名与带册码旧名。用法：python3 -I apps/chinese/tool/retag_kp.py（仓库根目录）
"""
import collections
import glob
import json
import pathlib
import re

repo = pathlib.Path(__file__).resolve().parent.parent.parent.parent
data = repo / "apps/chinese/assets/tongbian/g3a"
idm = {e["mapId"]: e["serviceId"] for e in json.load(open(repo / "docs/data/chinese-g3a-kp-idmap.json", encoding="utf-8"))["map"]}
# 课号 -> (单元, lNN)
lesson_slot = {}
unit_extra = {}
for f in sorted(glob.glob(str(repo / "apps/chinese/assets/exam/chinese-g3a-unit0*-kp-list.json"))):
    for k in json.load(open(f, encoding="utf-8"))["knowledgePoints"]:
        _, _, u, l, t = k["id"].split(".")
        u = int(u[1:])
        if k["lesson"].isdigit():
            lesson_slot[int(k["lesson"])] = (u, l)
        else:
            unit_extra.setdefault(u, {})[t] = k["id"]


def kp(unit, lesson, kind):
    """kind: pinyin/word/sentence（按课）；extend/element（按单元）；composition 等单元级。"""
    if kind in ("pinyin", "word", "sentence") and lesson in lesson_slot:
        u, l = lesson_slot[lesson]
        key = "zh.g3a.u%02d.%s.%s" % (u, l, kind)
        if key not in idm:  # 个别课（如第 7 课）没有句子点：并到词语点
            key = "zh.g3a.u%02d.%s.word" % (u, l)
        return idm[key]
    if kind in ("extend", "element"):
        return idm[unit_extra[unit][kind]]
    if kind in ("composition", "speak", "poem", "reading", "booklist", "sample"):
        return idm["zh.g3a.u%02d.unit.%s" % (unit, kind)]
    return idm[unit_extra[unit]["extend"]]


def path(name):
    for n in (name, name.replace("chinese-", "chinese-g3a-", 1)):
        p = data / n
        if p.exists():
            return p
    raise SystemExit("缺文件 " + name)


def load(p):
    """读文件并记下原排版（缩进 1 或 2；课后题文件是每课一行的特殊排版），写回时保持。"""
    text = p.read_text(encoding="utf-8")
    obj = json.loads(text)
    for ind in (2, 1):
        if json.dumps(obj, ensure_ascii=False, indent=ind) == text.rstrip("\n"):
            FMT[p] = ind
            NL[p] = text[len(text.rstrip("\n")):]
            return obj
    if "lessons" in obj and '\n  {"lesson"' in text:
        FMT[p] = "lines"
        NL[p] = "\n"
        return obj
    raise SystemExit("不认识的排版：" + str(p))


FMT = {}
NL = {}


def save(p, obj):
    fmt = FMT[p]
    if fmt == "lines":
        head = {k: v for k, v in obj.items() if k != "lessons"}
        lines = [json.dumps(l, ensure_ascii=False) for l in obj["lessons"]]
        body = ",\n".join("  " + l for l in lines)
        # 顶层键顺序与原文件一致：lessons 在末尾
        out = json.dumps(head, ensure_ascii=False, indent=1)[:-2] + ',\n "lessons": [\n' + body + "\n ]\n}\n"
        p.write_text(out, encoding="utf-8")
    else:
        p.write_text(json.dumps(obj, ensure_ascii=False, indent=fmt) + NL[p], encoding="utf-8")


stats = collections.Counter()


def tag(o, code, label):
    o["knowledgePoints"] = [code]
    stats[label] += 1


# 1. 单元题库
for u in range(1, 9):
    p = data / ("chinese-unit%d.json" % u)
    d = load(p)
    for x in d["stepA_match"]["pairs"]:
        tag(x, kp(u, x["lesson"], "pinyin"), "match")
    cp = d["stepB_cardplay"]
    for x in [cp["start"]] + cp["hand"]:
        tag(x, kp(u, x["lesson"], "pinyin"), "cardplay")
    for x in d["stepC_falling"]["targets"]:
        tag(x, kp(u, x["lesson"], "pinyin"), "falling")
    for x in d["stepSentenceFill"]["questions"]:
        tag(x, kp(u, x["lesson"], "word"), "sentence")
    for x in d["stepTransfer"]["questions"]:
        tag(x, kp(u, x["lesson"], "sentence"), "transfer")
    for x in d["stepD_reading"]["questions"]:
        tag(x, kp(u, 0, "element"), "reading")
    save(p, d)
    # 词语接龙
    p = path("chinese-unit%d-wordchain-items.json" % u)
    w = load(p)
    for x in w["items"]:
        tag(x, kp(u, x["params"]["lesson"], "word"), "wordchain")
    save(p, w)

# 2. 课后题要点
kpmap = json.load(open(repo / "docs/data/chinese-g3a-lesson-kp-map.json", encoding="utf-8"))["lessons"]
p = path("chinese-after-class-items.json")
d = load(p)
for les in d["lessons"]:
    n = les["lesson"]
    acs = kpmap[str(n)]["afterClassItems"]
    unit = les["unit"]
    code = lambda i: idm["zh.g3a.u%02d.l%02d.ac%d" % (unit, n, i)]
    card_to_ac = {}
    for i, a in enumerate(acs, 1):
        for pid in a.get("productIds", []):
            m = re.fullmatch(r"after-class-l%d#card(\d+)" % n, pid)
            if m:
                card_to_ac[int(m.group(1))] = i
    ncards = len(les["cards"])
    for j, it in enumerate(les["items"]):
        card = min(j // 2 + 1, ncards)
        if card in card_to_ac:
            i = card_to_ac[card]
        elif ncards == len(acs):
            i = card
        else:
            i = 1
        tag(it, code(i), "afterclass")
save(p, d)

# 3. 文字找茬
p = path("chinese-spot-items.json")
d = load(p)
for blk in d["units"]:
    for it in blk["items"]:
        tag(it, kp(blk["unit"], 0, "extend"), "spot")
save(p, d)

# 4. 字词练习组（识字加油站、多音字、字音连线等）与园地
GROUP_KIND = [("composition", "composition"), ("speak", "speak"), ("reading-bar", "reading"), ("poem", "poem"), ("sample", "sample")]


def kind_of(gid):
    for pre, k in GROUP_KIND:
        if gid.startswith(pre):
            return k
    return "extend"


p = path("chinese-textbook-point-items.json")
d = load(p)
for g in d["groups"]:
    tag(g, kp(g["unit"], 0, kind_of(g["id"])), "textbook-point")
save(p, d)
for u in range(1, 9):
    p = data / ("chinese-garden-unit%d.json" % u)
    if not p.exists():
        continue
    d = load(p)
    for g in d["groups"]:
        tag(g, kp(g["unit"], 0, kind_of(g["id"])), "garden")
    save(p, d)
print(dict(stats), sum(stats.values()))

# 5. docs/data 里有拷贝的，同步（asset_sync_test、unit_import_test 要求逐字节一致；拷贝名可能带册码）
import shutil
for f in data.glob("*.json"):
    for n in (f.name, f.name.replace("chinese-", "chinese-g3a-", 1)):
        q = repo / "docs/data" / n
        if q.exists() and q.read_bytes() != f.read_bytes():
            shutil.copyfile(f, q)
