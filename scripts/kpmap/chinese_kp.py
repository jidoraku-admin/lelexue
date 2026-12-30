"""语文 kp-map 的点（CH-240）：给教材点编号并与服务端编码一一对应。

语文 kp-map 没有点编码，这里按固定规则生成 mapId（顺序固定，改规则须同步改映射文件）：
1. 单元考试点（apps/chinese/assets/exam/chinese-g3a-unitNN-kp-list.json 的 knowledgePoints[].id，
   形如 zh.g3a.u01.l01.pinyin / word / sentence / extend / element）：沿用原编号，按文件顺序。
2. 课后题（docs/data/chinese-g3a-lesson-kp-map.json 的 lessons[课].afterClassItems，含园地条目）：
   zh.g3a.uNN.lMM.acK（课号 MM 两位，园地条目写 gMM；K 从 1 起）。
3. 单元里的习作、口语交际、古诗、快乐读书吧、快乐读书吧书目、例文任务：zh.g3a.uNN.unit.<类>
   （类：composition / speak / poem / reading / booklist / sample）。语文要素、语文园地等已由 1 里的 element、extend 对应。
mapId 的类（A/B/C）：element、sentence、课后题、习作、口语交际、古诗为 A；pinyin、word、extend 为 B；读书吧类为 C。
"""
import glob
import json
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
UNIT_KIND = {"习作": "composition", "口语交际": "speak", "古诗": "poem",
             "快乐读书吧": "reading", "快乐读书吧书目": "booklist", "例文任务": "sample"}
CLASS_BY_TYPE = {"element": "A", "sentence": "A", "pinyin": "B", "word": "B", "extend": "B"}
CLASS_BY_KIND = {"composition": "A", "speak": "A", "poem": "A", "reading": "C", "booklist": "C", "sample": "B"}


def points(root=ROOT):
    """返回 [(mapId, 单元号 1~8, 类)]，顺序固定。"""
    out = []
    for f in sorted(glob.glob(str(root / "apps/chinese/assets/exam/chinese-g3a-unit0*-kp-list.json"))):
        for k in json.load(open(f, encoding="utf-8"))["knowledgePoints"]:
            unit = int(k["id"].split(".")[2][1:])
            out.append((k["id"], unit, CLASS_BY_TYPE[k["type"]]))
    m = json.load(open(root / "docs/data/chinese-g3a-lesson-kp-map.json", encoding="utf-8"))
    def lkey(k):
        return (1, int(k[1:])) if not k.isdigit() else (0, int(k))
    for key in sorted(m["lessons"], key=lkey):
        les = m["lessons"][key]
        tag = ("l%02d" % int(key)) if key.isdigit() else ("g%02d" % int(key[1:]))
        for i, _ in enumerate(les["afterClassItems"], 1):
            out.append(("zh.g3a.u%02d.%s.ac%d" % (les["unit"], tag, i), les["unit"], "A"))
    for u in sorted(m["unitItems"], key=int):
        for it in m["unitItems"][u]:
            kind = UNIT_KIND.get(it["kind"])
            if kind:
                out.append(("zh.g3a.u%02d.unit.%s" % (int(u), kind), int(u), CLASS_BY_KIND[kind]))
    return out
