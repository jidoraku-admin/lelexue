#!/usr/bin/env python3
"""导出「学」页要朗读的文字清单（数学、物理、化学），并生成念法（公式、单位、符号读成汉字）。

用法：python3 scripts/narration/export_narration.py [--check]
输出：docs/data/narration/<科目>-narration.json 与 reading-rules-<科目>.md
指纹：fp = sha1(页面交给朗读的原文，UTF-8) 的前 16 位十六进制；文字改了指纹就变，
      对不上打包音频时页面自动退回浏览器语音，不会读旧稿。
--audio：对照各科 assets/narration/<科目>/manifest.json，列出缺音频、过期音频、缺文件（过期或缺文件退出码 1，缺音频只报数量）。
--check：不写文件，只检查已提交的清单是否与现有文字一致，并列出念法没覆盖的符号（有则退出码 1）。
"""
import collections
import glob
import hashlib
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import reading_rules as R  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "docs", "data", "narration")
SUBJECTS = {
    "math": ("apps/math/assets/pep/g3a/learn/unit*.json", "数学"),
    "physics": ("apps/physics/assets/pep/g8a/learn/ch*.json", "物理"),
    "chemistry": ("apps/chemistry/assets/rj/g9a/learn/unit*.json", "化学"),
}


def fingerprint(text: str) -> str:
    return hashlib.sha1(text.encode("utf-8")).hexdigest()[:16]


_unit_alt = "|".join(re.escape(u) for u in sorted(R.UNITS, key=len, reverse=True))
_formula_alt = "|".join(re.escape(f) for f in sorted(R.FORMULAS, key=len, reverse=True))
_word_alt = "|".join(re.escape(w) for w in sorted(R.WORDS, key=len, reverse=True))
_sub = "".join(R.SUB)
_sup = "".join(R.SUP)
TOKEN = re.compile(
    r"(?P<page>P\d+)"
    r"|(?P<word>%s)" % _word_alt
    + r"|(?P<formula>%s)" % _formula_alt
    + r"|(?P<pow>10[%s]+)" % _sup
    + r"|(?P<cunit>%s)" % "|".join(re.escape(u) for u in sorted(R.UNITS, key=len, reverse=True) if "/" in u)
    + r"|(?P<frac>\d+/\d+)"
    + r"|(?P<pct>\d+(?:\.\d+)?%)"
    + r"|(?P<numunit>-?\d+(?:\.\d+)?\s*(?:%s)(?![A-Za-z]))" % _unit_alt
    + r"|(?P<num>\d+(?:[.,]\d+)*)"
    + r"|(?P<chem>(?:[A-Z][a-z]?[%s]*){1,8})(?![A-Za-z])" % _sub
    + r"|(?P<latin>[A-Za-z]+)"
    + r"|(?P<sup>[%s]+)" % _sup
    + r"|(?P<sub>[%s]+)" % _sub
    + r"|(?P<sym>[×÷+=<>≈≠≤≥π√%%°−\-()（）℃])"
)


class Reader:
    def __init__(self):
        self.used = collections.OrderedDict()  # 规则名 -> [次数, 例子]
        self.unresolved = collections.Counter()

    def _hit(self, rule, example):
        e = self.used.setdefault(rule, [0, example])
        e[0] += 1

    def spoken(self, text: str) -> str:
        def rep(m):
            k = m.lastgroup
            t = m.group(0)
            if k == "page":
                self._hit("页码 P14 → 第十四页", t)
                return "第" + R.cn_int(int(t[1:])) + "页"
            if k == "word":
                self._hit("固定读法（缩写）", t)
                return R.WORDS[t]
            if k == "formula":
                self._hit("化学式整体读法", t)
                return R.FORMULAS[t]
            if k == "pow":
                self._hit("10 的 n 次方", t)
                return "十的" + R.cn_int(int("".join(R.SUP[c] for c in t[2:]))) + "次方"
            if k == "cunit":
                self._hit("单独单位：" + t, t)
                return R.UNITS[t]
            if k == "frac":
                a, b = t.split("/")
                self._hit("分数 1/4 → 四分之一", t)
                return R.cn_int(int(b)) + "分之" + R.cn_int(int(a))
            if k == "pct":
                self._hit("百分数 78% → 百分之七十八", t)
                return "百分之" + R.cn_num(t[:-1])
            if k == "numunit":
                mm = re.match(r"(-?)(\d+(?:\.\d+)?)\s*(.*)$", t)
                neg, n, u = mm.groups()
                self._hit("数字加单位（单位读汉字）：" + u, t)
                return ("负" if neg else "") + R.cn_num(n) + R.UNITS[u]
            if k == "num":
                self._hit("数字读汉字", t)
                return R.cn_num(t)
            if k == "chem":
                return self._chem(t)
            if k == "latin":
                if t in R.UNITS:
                    self._hit("单独单位：" + t, t)
                    return R.UNITS[t]
                if t in R.VARS:
                    self._hit("变量字母", t)
                    return R.VARS[t]
                self.unresolved[t] += 1
                return t
            if k in ("sup", "sub"):
                digits = "".join((R.SUP | R.SUB)[c] for c in t)
                self._hit("上下标数字", t)
                return R.cn_int(int(digits))
            if k == "sym":
                if t == "-":
                    a, b = m.start(), m.end()
                    tight = a > 0 and b < len(m.string) and m.string[a - 1].isdigit() and m.string[b].isdigit()
                    if tight:  # 编号：实验 1-1 → 实验 一杠一
                        self._hit("编号连字符 1-1 → 一杠一", "1-1")
                        return "杠"
                    self._hit("减号（前后有空格）- → 减", t)
                    return "减"
                if t in "()（）":
                    self._hit("括号读成停顿", t)
                else:
                    self._hit("符号：" + t + " → " + R.SYMBOLS[t], t)
                return R.SYMBOLS[t]
            return t

        return TOKEN.sub(rep, text)

    def _chem(self, t):
        if t in R.UNITS:
            self._hit("单独单位：" + t, t)
            return R.UNITS[t]
        parts = re.findall(r"([A-Z][a-z]?)([%s]*)" % _sub, t)
        if all(el in R.ELEMENTS for el, _ in parts):
            if len(parts) == 1 and not parts[0][1]:
                self._hit("元素符号读元素名", t)
                return R.ELEMENTS[parts[0][0]]
            out = ""
            for el, sb in parts:
                out += R.ELEMENTS[el]
                if sb:
                    out += R.cn_int(int("".join(R.SUB[c] for c in sb)))
            self._hit("化学式（没有整体读法，按元素名加下标，需核对）", t)
            self.unresolved["化学式待核对：" + t] += 1
            return out
        if len(parts) == 1 and len(t) == 1 and t in R.VARS:
            self._hit("变量字母", t)
            return R.VARS[t]
        self.unresolved[t] += 1
        return t


def items_of(subject):
    pat, _ = SUBJECTS[subject]
    for f in sorted(glob.glob(os.path.join(ROOT, pat))):
        d = json.load(open(f, encoding="utf-8"))
        unit = os.path.splitext(os.path.basename(f))[0]
        for l in d["lessons"]:
            lid = l["lessonId"]
            for i, s in enumerate(l.get("screens", [])):
                t = s.get("type", "")
                c = s.get("check")
                kp = s.get("keyPoints") or []
                if subject == "physics":
                    if t == "check" and c:
                        yield unit, lid, i, "check", c.get("stem", "") + "。" + "；".join(map(str, c.get("options", [])))
                    elif t == "keypoints":
                        yield unit, lid, i, "keypoints", "本节要点。" + "；".join(kp)
                    elif s.get("text"):
                        yield unit, lid, i, t, s["text"]
                elif subject == "chemistry":
                    if s.get("text"):
                        yield unit, lid, i, t, s["text"]
                    if c and c.get("stem"):
                        yield unit, lid, i, "check", c["stem"]
                    if kp:
                        yield unit, lid, i, "keypoints", "本课题要点。" + "。".join(kp)
                else:
                    if s.get("text"):
                        yield unit, lid, i, t, s["text"]
    if subject == "chemistry":
        f = os.path.join(ROOT, "apps/chemistry/assets/rj/g9a/learn/explain_scripts.json")
        for l in json.load(open(f, encoding="utf-8"))["lessons"]:
            sc = l.get("script") or {}
            if sc.get("what"):
                yield "explain", l["lessonId"], -1, "explain", "%s。%s。%s" % (sc["what"], sc.get("why", ""), sc.get("demo", ""))


def build(subject):
    rd = Reader()
    seen = {}
    for unit, lid, i, kind, text in items_of(subject):
        fp = fingerprint(text)
        if fp in seen:
            seen[fp]["where"].append("%s#%d" % (lid, i))
            continue
        seen[fp] = {
            "fp": fp, "unit": unit, "lesson": lid, "screen": i, "kind": kind,
            "text": text, "spoken": rd.spoken(text), "where": ["%s#%d" % (lid, i)],
        }
    items = list(seen.values())
    doc = {"schema": 1, "subject": subject, "fingerprint": "sha1(text 的 UTF-8) 前 16 位",
           "count": len(items), "chars": sum(len(x["text"]) for x in items), "items": items}
    return doc, rd


def report(subject, doc, rd):
    name = SUBJECTS[subject][1]
    L = ["# %s朗读念法表（草稿，待%s线程核对）" % (name, name), "",
         "由 `scripts/narration/export_narration.py` 按 `scripts/narration/reading_rules.py` 生成。",
         "核对办法：直接改 `reading_rules.py` 里的规则表，重跑脚本，本页和清单一起更新。", "",
         "共 %d 条不同文字，%d 字。" % (doc["count"], doc["chars"]), "",
         "## 已用到的规则（次数，例子 → 读法）", "", "| 规则 | 次数 | 例子 | 读法 |", "|---|---|---|---|"]
    ex = {}
    for it in doc["items"]:
        pass
    for rule, (n, e) in rd.used.items():
        L.append("| %s | %d | `%s` | %s |" % (rule, n, e, Reader().spoken(e)))
    L += ["", "## 没有规则覆盖，需要补（%d 项）" % len(rd.unresolved), ""]
    for tok, n in rd.unresolved.most_common():
        L.append("- `%s` ×%d" % (tok, n))
    if not rd.unresolved:
        L.append("（无）")
    L += ["", "## 抽样（原文 → 念法，每种规则各取最早一条含它的）", ""]
    shown = 0
    for it in doc["items"]:
        if it["spoken"] != it["text"] and shown < 12:
            L.append("- 原文：%s\n  念法：%s" % (it["text"][:120], it["spoken"][:120]))
            shown += 1
    return "\n".join(L) + "\n"


def audio_report(subject, doc):
    """对照 assets/narration/<科目>/manifest.json：缺音频、文字改了音频没更新、清单指到不存在的文件。"""
    base = os.path.join(ROOT, "apps", subject, "assets", "narration", subject)
    path = os.path.join(base, "manifest.json")
    fps = {it["fp"]: it for it in doc["items"]}
    if not os.path.exists(path):
        return {"has_manifest": False, "missing": list(fps), "stale": [], "nofile": []}
    man = json.load(open(path, encoding="utf-8"))
    return {
        "has_manifest": True,
        "missing": [f for f in fps if f not in man],
        "stale": [f for f in man if f not in fps],
        "nofile": [f for f, n in man.items() if not os.path.exists(os.path.join(base, n))],
    }


def main():
    if "--audio" in sys.argv:
        bad = 0
        for sub in SUBJECTS:
            doc, _ = build(sub)
            r = audio_report(sub, doc)
            total = doc["count"]
            if not r["has_manifest"]:
                print("%s：还没有配音清单，%d 条全部缺音频（朗读时退回浏览器语音）" % (sub, total))
                continue
            print("%s：共 %d 条，已配音 %d，缺音频 %d，文字改了音频没更新 %d，清单指到不存在的文件 %d" % (
                sub, total, total - len(r["missing"]), len(r["missing"]), len(r["stale"]), len(r["nofile"])))
            for k in ("stale", "nofile"):
                for f in r[k]:
                    print("  [%s] %s" % ({"stale": "过期", "nofile": "无文件"}[k], f))
            bad += len(r["stale"]) + len(r["nofile"])
        sys.exit(1 if bad else 0)
    check = "--check" in sys.argv
    bad = 0
    os.makedirs(OUT, exist_ok=True)
    for sub in SUBJECTS:
        doc, rd = build(sub)
        text = json.dumps(doc, ensure_ascii=False, indent=1) + "\n"
        path = os.path.join(OUT, "%s-narration.json" % sub)
        if check:
            old = open(path, encoding="utf-8").read() if os.path.exists(path) else ""
            if old != text:
                print("[过期] %s：文字已改，清单没更新" % sub)
                bad += 1
            if rd.unresolved:
                print("[缺念法] %s：%s" % (sub, "、".join(rd.unresolved)))
                bad += 1
        else:
            open(path, "w", encoding="utf-8").write(text)
            open(os.path.join(OUT, "reading-rules-%s.md" % sub), "w", encoding="utf-8").write(report(sub, doc, rd))
        print("%s：%d 条，%d 字，未覆盖 %d" % (sub, doc["count"], doc["chars"], len(rd.unresolved)))
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
