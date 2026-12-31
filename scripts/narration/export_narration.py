#!/usr/bin/env python3
"""导出「学」页要朗读的文字清单（数学、物理、化学），并生成念法（公式、单位、符号读成汉字）。

用法：python3 scripts/narration/export_narration.py [--check]
输出：docs/data/narration/<科目>-narration.json 与 reading-rules-<科目>.md
指纹：fp = sha1(页面交给朗读的原文，UTF-8) 的前 16 位十六进制；文字改了指纹就变，
      对不上打包音频时页面自动退回浏览器语音，不会读旧稿。
--lesson <科目> <课 id> <输出目录>：导出一课的配音交付包（清单、念法、清单模板）。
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
_word_alt = "|".join(re.escape(w) for w in sorted(R.WORDS, key=len, reverse=True))
_sub = "".join(R.SUB)
_sup = "".join(R.SUP)
_cunit_alt = "|".join(re.escape(u) for u in sorted(R.UNITS, key=len, reverse=True) if "/" in u or "³" in u)
TOKEN = re.compile(
    r"(?P<page>P\d+)"
    r"|(?P<word>%s)" % _word_alt
    + r"|(?P<pow>10[%s]+)" % _sup
    + r"|(?P<cunit>%s)" % _cunit_alt
    + r"|(?P<frac>\d+/\d+)"
    + r"|(?P<pct>\d+(?:\.\d+)?%)"
    + r"|(?P<numunit>-?\d+(?:\.\d+)?\s*(?:%s)(?![A-Za-z]))" % _unit_alt
    + r"|(?P<num>\d+(?:[.,]\d+)*)"
    + r"|(?P<chem>(?:[A-Z][a-z]?[%s]*){1,8})(?![A-Za-z])" % _sub
    + r"|(?P<latin>[A-Za-z]+)"
    + r"|(?P<sup>[%s]+)" % _sup
    + r"|(?P<sub>[%s]+)" % _sub
    + r"|(?P<sym>[×÷+＋=<>≈≠≤≥π√%%°−\-()（）℃/○∠])"
)
OPS = "=/×÷+−-(（·"
OPS_AFTER = "=/×÷+−-)）·"
MEASURE_AFTER_TWO = "倍个只层次条张支本袋颗道种组份块段节"
_FORMULA_PAREN = re.compile(r"^[0-9A-Za-zρ₀-₉\s×÷+−\-=/.]+$")
_NOT_TWO_UNITS = {"℃", "°C", "°"}
# 数学：单独的 2 在这些量词、计量单位前念「两」（两米、两个、两盒、两行、两千克）；
# 算式里的数、第二、十二、二十、二分之一不受影响（它们不是单独的 2 后跟量词）。
MATH_TWO_BEFORE = re.compile(r"(?:场|毫米|厘米|分米|千米|公里|千克|公斤|吨|米|克|盒|行|朵|人|元|角|升|毫升|瓶|筐|排|列|层|格|站|分钟|小时|天|周|年|岁)")


def _unit_context(text, m):
    """大写单个字母（N、A、V、W、J……）只在「单位是 N」这类上下文里才读单位；
    「氮 N」「A 杯」「B 超」里读字母。数字后面的「15 N」由 numunit 规则读「十五牛」，不走这里。"""
    before = text[max(0, m.start() - 6):m.start()].rstrip(" （(：:")
    return before.endswith(("单位是", "单位为", "单位叫", "单位", "符号是", "符号为", "简称"))


class Reader:
    def __init__(self, math=False):
        self.math = math
        self.used = collections.OrderedDict()  # 规则名 -> [次数, 例子]
        self.unresolved = collections.Counter()

    def _hit(self, rule, example):
        e = self.used.setdefault(rule, [0, example])
        e[0] += 1

    def _n(self, digits: str) -> str:
        """整数读法；数学里单独的 2 读「两」，2000、200 读两千、两百。"""
        if self.math:
            return "两" if digits == "2" else R.cn_num(digits, liang=True)
        return R.cn_int(int(digits))

    # ---- 先整句处理的规则（带上下文）----
    def _pre(self, text: str) -> str:
        def page_range(m):
            self._hit("页码范围 P139-140 → 第一百三十九到一百四十页", m.group(0))
            return "第%s到%s页" % (R.cn_int(int(m.group(1))), R.cn_int(int(m.group(2))))
        text = re.sub(r"P(\d+)\s*[-–]\s*(\d+)", page_range, text)

        # 数学：同一屏里千米和整千的米同时出现（2 千米与 2000 米同音），千米读公里（两公里、四公里）
        if self.math and re.search(r"\d+\s*千米", text) and re.search(r"(?<![\d.])\d*[1-9]000\s*米|等于多少米", text):
            self._hit("同屏有整千的米：N 千米 → N公里（两公里）", "2 千米")
            text = re.sub(r"(\d+)\s*千米", lambda m: self._n(m.group(1)) + "公里", text)

        # 数学：进率读口语（1000 米与 1 千米同音，改读公里、公斤区分）；编号读「型」；比大小的 ○ 读「和…比一比」
        for pat, sub, why in (
            (r"1\s*千米\s*=\s*1000\s*米", "一公里等于一千米", "进率 1 千米 = 1000 米 → 一公里等于一千米"),
            (r"1\s*千米换成\s*1000\s*米", "一公里换成一千米", "换算 1 千米换成 1000 米 → 一公里换成一千米"),
            (r"1\s*千克\s*=\s*1000\s*克", "一公斤等于一千克", "进率 1 千克 = 1000 克 → 一公斤等于一千克"),
            (r"(\d+)\s*千米\s*=\s*(\d+)\s*米", lambda m: "%s公里等于%s米" % (self._n(m.group(1)), self._n(m.group(2))), "换算 N 千米 = M 米 → N公里等于M米（同音，读公里）"),
            (r"(\d+)\s*千克\s*=\s*(\d+)\s*克", lambda m: "%s公斤等于%s克" % (self._n(m.group(1)), self._n(m.group(2))), "换算 N 千克 = M 克 → N公斤等于M克（同音，读公斤）"),
            (r"[（(]1-4-1[）)]", "，一四一型，", "展开图编号（1-4-1）→ 一四一型"),
            (r"[（(]3-3[）)]", "，三三型，", "展开图编号（3-3）→ 三三型"),
            (r"○\s*([^，。；]+)", r"，和 \1，比一比", "比大小 ○ → ，和…比一比"),
            (r"所以填\s*<", "所以填小于号", "所以填 < → 小于号"),
            (r"所以填\s*>", "所以填大于号", "所以填 > → 大于号"),
            (r"所以填\s*=", "所以填等于号", "所以填 = → 等于号"),
        ):
            if re.search(pat, text):
                self._hit(why, why.split(" → ")[0])
                text = re.sub(pat, sub, text)

        def valence(m):
            self._hit("化合价 为 +1 → 为正一价", m.group(0))
            tail = "" if text[m.end():m.end() + 1] == "价" else "价"
            return "%s%s%s%s" % (m.group(1), "正" if m.group(2) == "+" else "负", R.cn_int(int(m.group(3))), tail)
        text = re.sub(r"(为|是)\s*([+−-])(\d+)(?!\d)", valence, text)

        def paren(m):
            inner, before = m.group(1), text[:m.start()]
            sym = inner.strip()
            if sym in R.UNITS and before.endswith(R.UNITS[sym]):
                self._hit("单位后括号里的符号不重复读（赫兹（Hz））", m.group(0))
                return ""
            if sym in R.WORDS_FULL and before.endswith(R.WORDS_FULL[sym]):
                self._hit("全称后括号里的缩写不重复读（空气质量指数（AQI））", m.group(0))
                return ""
            if self.math and _FORMULA_PAREN.match(inner) and re.search(r"[×÷+−\-/]", inner) and "=" not in inner:
                self._hit("数学小括号算式读成「…的和（差、积、商）」，不念括号", m.group(0))
                ops = set(re.findall(r"[+−\-×÷]", inner))
                add, sub = "+" in ops, bool(ops & {"−", "-"})
                if add or sub:  # 最后算的是加减
                    w = "结果" if add and sub else ("和" if add else "差")
                else:
                    w = "结果" if "×" in ops and "÷" in ops else ("积" if "×" in ops else "商")
                return " " + inner.strip() + "的" + w + "，"
            if _FORMULA_PAREN.match(inner) and re.search(r"[×÷+−\-=/]", inner):
                self._hit("公式括号读「括号…括号」", m.group(0))
                return " 括号 " + inner + " 括号 "
            return m.group(0)
        def unit_paren(m):
            self._hit("数字后括号里只有单位或量词：去掉括号（20（支）→ 二十支）", m.group(0))
            return m.group(1)
        text = re.sub(r"(?<=[0-9])\s*[（(]([一-鿿]{1,3})[）)]", unit_paren, text)
        text = re.sub(r"[（(]([^（()）]*)[）)]", paren, text)

        # 长度换算开头：口语说「一公里等于一千米」（km 单独读「千米」，两边听起来一样像重复）
        if re.search(r"1\s*km\s*=\s*1000\s*m(?![A-Za-z])", text):
            self._hit("1 km = 1000 m → 一公里等于一千米", "1 km = 1000 m")
            text = re.sub(r"1\s*km\s*=\s*1000\s*m(?![A-Za-z])", "一公里等于一千米", text)

        # 化学方程式、文字表达式里的箭头：条件在箭头前（点燃→）读「点燃，生成」，催化剂读「二氧化锰作催化剂，生成」，
        # 光是箭头读「生成」；全角 ＋ 和半角 + 一样读「加」。
        if "→" in text:
            self._hit("反应箭头 → 读「生成」（点燃→ 读「点燃，生成」）", "→")
            text = re.sub(r"(点燃|高温|加热|通电|光照)\s*→\s*", r"\1，生成 ", text)
            text = re.sub(r"二氧化锰\s*→\s*", "二氧化锰作催化剂，生成 ", text)
            text = re.sub(r"\s*→\s*", " 生成 ", text)
        if "＋" in text:
            self._hit("全角加号 ＋ 读「加」", "＋")
            text = re.sub(r"\s*＋\s*", " + ", text)

        if "～" in text or "~" in text:
            self._hit("范围 ～ → 到", "1～2")
            text = text.replace("～", "到").replace("~", "到")
        if "ρ" in text:
            self._hit("密度符号 ρ → 柔", "ρ")
            text = re.sub(r"ρ(?=[A-Za-z])", "柔 ", text).replace("ρ", "柔")
        text = re.sub(r"(?<=[A-Za-z])[-−–‑](?=[A-Za-z])", " ", text)  # m-V 图像：不读「减」
        return text

    def _is_formula_var(self, text, m):
        """单个字母在公式里（等号、除号旁、下标前、量名后）→ 变量，不读单位。"""
        a, b = m.start(), m.end()
        i = a - 1
        while i >= 0 and text[i] == " ":
            i -= 1
        j = b
        while j < len(text) and text[j] == " ":
            j += 1
        prev = text[i] if i >= 0 else ""
        nxt = text[j] if j < len(text) else ""
        if b < len(text) and text[b].isdigit() and len(m.group(0)) == 1:
            return True  # m1、m2：带数字脚标的变量
        if prev in OPS or prev == "柔" or (prev.isascii() and prev.isalpha()) or (nxt.isascii() and nxt.isalpha()) or nxt in OPS_AFTER or (b < len(text) and text[b] in _sub):
            return True
        before = text[max(0, a - 4):a].rstrip(" （(")
        return before.endswith(R.QUANTITY_WORDS)

    def spoken(self, text: str) -> str:
        if self.math:
            # 问「先算什么」的题：念括号算式等于说出答案，改成「看一看屏幕上的算式」
            text = re.sub(r"算\s*[（(][^，。？]*?，(?=[^。？]*先算什么)", "看一看屏幕上的算式，", text)
        text = self._pre(text)

        def rep(m):
            k = m.lastgroup
            t = m.group(0)
            if k == "page":
                self._hit("页码 P14 → 第十四页", t)
                return "第" + R.cn_int(int(t[1:])) + "页"
            if k == "word":
                self._hit("固定读法（缩写）", t)
                return R.WORDS[t]
            if k == "pow":
                self._hit("10 的 n 次方", t)
                return "十的" + R.cn_int(int("".join(R.SUP[c] for c in t[2:]))) + "次方"
            if k == "cunit":
                self._hit("单独复合单位：" + t, t)
                return R.UNITS[t]
            if k == "frac":
                a, b = t.split("/")
                self._hit("分数 1/4 → 四分之一", t)
                return R.cn_int(int(b)) + "分之" + R.cn_int(int(a))
            if k == "pct":
                n = t[:-1]
                self._hit("百分数 78% → 百分之七十八；100% → 百分之百", t)
                return "百分之百" if n == "100" else "百分之" + R.cn_num(n)
            if k == "numunit":
                mm = re.match(r"(-?)(\d+(?:\.\d+)?)\s*(.*)$", t)
                neg, n, u = mm.groups()
                self._hit("数字加单位（单位读汉字）：" + u, t)
                if neg and u in ("℃", "°C"):
                    pre = "零下"
                else:
                    pre = "负" if neg else ""
                num = "两" if n == "2" and u not in _NOT_TWO_UNITS else R.cn_num(n, liang=u not in _NOT_TWO_UNITS)
                return pre + num + R.UNITS[u]
            if k == "num":
                self._hit("数字读汉字", t)
                nxt = text[m.end():].lstrip()[:1]
                if self.math and text[:m.start()].rstrip().endswith("第"):
                    return R.cn_num(t)  # 第 2 个：序数读二，不读两
                if t == "2" and nxt and nxt in MEASURE_AFTER_TWO:
                    return "两"
                if self.math and t == "2" and MATH_TWO_BEFORE.match(text[m.end():].lstrip()):
                    self._hit("单独的 2 在量词、单位前读两（两米、两盒、两行）", "2 米")
                    return "两"
                liang = bool(nxt) and nxt in MEASURE_AFTER_TWO
                if self.math and MATH_TWO_BEFORE.match(text[m.end():].lstrip()):
                    liang = True  # 2000 米、200 克：两千、两百
                return R.cn_num(t, liang=liang)
            if k == "chem":
                return self._chem(t, text, m)
            if k == "latin":
                return self._latin(t, text, m)
            if k in ("sup", "sub"):
                digits = "".join((R.SUP | R.SUB)[c] for c in t)
                self._hit("上下标数字", t)
                return " " + R.cn_int(int(digits)) if k == "sub" else R.cn_int(int(digits))
            if k == "sym":
                if t == "-":
                    a, b = m.start(), m.end()
                    tight = a > 0 and b < len(m.string) and m.string[a - 1].isdigit() and m.string[b].isdigit()
                    if tight:  # 编号：实验 1-1 → 实验 一杠一
                        self._hit("编号连字符 1-1 → 一杠一", "1-1")
                        return "杠"
                    self._hit("减号（前后有空格）- → 减", t)
                    return "减"
                if t == "∠":
                    after = m.string[m.end():m.end() + 1]
                    if after.isdigit() or (after.isascii() and after.isalpha() and after):
                        self._hit("∠1 → 角一（后面跟数字或字母）", "∠1")
                        return "角"
                    self._hit("单独的 ∠ → 角符号", t)
                    return "角符号"
                if t in "()（）":
                    self._hit("括号读成停顿", t)
                else:
                    self._hit("符号：" + t + " → " + R.SYMBOLS[t], t)
                return R.SYMBOLS[t]
            return t

        out = TOKEN.sub(rep, text)
        # 数字与后面的汉字之间不留空格（避免被当成停顿）
        unit_words = "|".join(sorted(set(R.UNITS.values()), key=len, reverse=True)) + "|" + "|".join(MEASURE_AFTER_TWO)
        if self.math:
            unit_words += "|" + MATH_TWO_BEFORE.pattern[3:-1]
        out = re.sub(r"(?<=[零一二三四五六七八九十百千万亿点两])[ \t]+(?=(?:%s))" % unit_words, "", out)
        out = re.sub(r"[ \t]{2,}", " ", out).strip()
        if self.math:
            out = out.replace("， ", "，")
        # 括号读成逗号后紧挨着别的标点：「，。」「，，」「；，」只留一个
        out = re.sub(r"，+(?=[。；：！？、])", "", out)
        out = re.sub(r"(?<=[。；：！？、])，+", "", out)
        return re.sub(r"，{2,}", "，", out).lstrip("，")

    def _latin(self, t, text, m):
        if len(t) == 1 and self._is_formula_var(text, m):
            self._hit("公式里的变量按字母读（不当单位）", t)
            return t
        if t in R.UNITS and not (len(t) == 1 and t.isupper() and not _unit_context(text, m)):
            self._hit("单独单位：" + t, t)
            return R.UNITS[t]
        if len(t) == 1:
            self._hit("单个字母按字母读", t)
            return t
        self.unresolved[t] += 1
        return t

    def _chem(self, t, text, m):
        if t in R.UNITS and not self._is_formula_var(text, m) and not (
            len(t) == 1 and t.isupper() and not _unit_context(text, m)
        ):
            self._hit("单独单位：" + t, t)
            return R.UNITS[t]
        parts = re.findall(r"([A-Z][a-z]?)([%s]*)" % _sub, t)
        if len(parts) == 1 and len(t) == 1:
            return self._latin(t, text, m)
        if not all(el in R.ELEMENTS for el, _ in parts):
            self.unresolved[t] += 1
            return t
        out = []
        for el, sb in parts:
            out.append(" ".join(el.upper()))
            if sb:
                out.append(R.cn_int(int("".join(R.SUB[c] for c in sb))))
        self._hit("化学式念字母和下标（Al₂O₃ → A L 二 O 三）", t)
        return " ".join(out)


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
                        yield unit, lid, i, "check", c.get("stem", "")  # 只念题干：页面选项洗牌，不能按数据顺序念（会先念出答案）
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
                    # 数学：与 apps/math/lib/learn/learn_page.dart 的 mathLearnSpeechText 保持一致。
                    # 小检查只念屏标题和题干（选项页面上会洗牌，不念）；要点屏念每一条。
                    if s.get("text"):
                        parts = [s["text"]]
                        if t == "check" and c:
                            parts.append(c.get("stem", ""))
                        if t == "keypoints":
                            parts.extend(map(str, kp))
                        yield unit, lid, i, t, "。".join(parts).replace("？。", "？").replace("！。", "！")
    if subject == "chemistry":
        f = os.path.join(ROOT, "apps/chemistry/assets/rj/g9a/learn/explain_scripts.json")
        for l in json.load(open(f, encoding="utf-8"))["lessons"]:
            sc = l.get("script") or {}
            if sc.get("what"):
                yield "explain", l["lessonId"], -1, "explain", "%s。%s。%s" % (sc["what"], sc.get("why", ""), sc.get("demo", ""))


_UNIT_WORDS_RE = "|".join(sorted(set(R.UNITS.values()), key=len, reverse=True))
# 运算符号后面直接跟单位词（中间没有数字）：公式里的变量被读成了单位，例如「v 等于 秒 除以 t」
_VAR_AS_UNIT = re.compile(r"(?:等于|除以|乘|加|减|括号|大于|小于)\s*(?:%s)(?![一-鿿])" % _UNIT_WORDS_RE)
_UNIT_THEN_LETTER = re.compile(r"(?:千米|厘米|毫米|分米|纳米|微米|千克|毫克|毫升|分钟|小时|赫兹|分贝|米|秒|伏|克)\s+[A-Za-z](?![A-Za-z])")
_VAR_AS_UNIT_TAIL = re.compile(r"(?:%s)\s*(?:等于|除以|乘)\s*[A-Za-z柔]" % _UNIT_WORDS_RE)


def variable_unit_violations(spoken: str):
    """公式里的变量不能读成单位。返回出问题的片段（没有就是空列表）。"""
    return (
        [m.group(0) for m in _VAR_AS_UNIT.finditer(spoken)]
        + [m.group(0) for m in _VAR_AS_UNIT_TAIL.finditer(spoken)]
        + [m.group(0) for m in _UNIT_THEN_LETTER.finditer(spoken)]  # 「米 V 图像」：m-V 的 m 被读成了米
    )


def build(subject):
    rd = Reader(math=(subject == "math"))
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
        L.append("| %s | %d | `%s` | %s |" % (rule, n, e, Reader(math=(subject == "math")).spoken(e)))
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
    named = set(man.values())
    files = [n for n in os.listdir(base) if n not in ("manifest.json", "spoken.json")]
    return {
        "has_manifest": True,
        "missing": [f for f in fps if f not in man],
        "stale": [f for f in man if f not in fps],
        "nofile": [f for f, n in man.items() if not os.path.exists(os.path.join(base, n))],
        "extra": sorted(n for n in files if n not in named),  # 没登记的多余文件
        "big": sorted(n for n in files if os.path.getsize(os.path.join(base, n)) > MAX_CLIP_BYTES),
    }


MAX_CLIP_BYTES = 300 * 1024  # 单条上限，超了拆屏


def write_spoken(subject, doc):
    """念法随包：{指纹: 念法}，没有配音时浏览器语音也读念法。只写和原文不同的。"""
    base = os.path.join(ROOT, "apps", subject, "assets", "narration", subject)
    os.makedirs(base, exist_ok=True)
    m = {it["fp"]: it["spoken"] for it in doc["items"] if it["spoken"] != it["text"]}
    with open(os.path.join(base, "spoken.json"), "w", encoding="utf-8") as f:
        json.dump(m, f, ensure_ascii=False, indent=0, sort_keys=True)
        f.write("\n")
    return len(m)


def export_lesson(subject, lesson_id, out_dir):
    """把一课要配音的文字导成交付包：清单（指纹、原文、念法）、说明、清单模板。"""
    doc, _ = build(subject)
    items = [it for it in doc["items"] if any(w.startswith(lesson_id + "#") for w in it["where"])]
    if not items:
        sys.exit("没有找到课 %s" % lesson_id)
    os.makedirs(out_dir, exist_ok=True)
    rows = [{"fp": it["fp"], "file": it["fp"] + ".mp3", "kind": it["kind"], "text": it["text"],
             "spoken": it["spoken"], "chars": len(it["spoken"])} for it in items]
    name = "%s-%s" % (subject, lesson_id)
    json.dump({"subject": subject, "lesson": lesson_id, "count": len(rows),
               "chars": sum(r["chars"] for r in rows), "items": rows},
              open(os.path.join(out_dir, name + ".json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    json.dump({r["fp"]: r["file"] for r in rows},
              open(os.path.join(out_dir, name + ".manifest.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return rows


def main():
    if "--lesson" in sys.argv:
        i = sys.argv.index("--lesson")
        subject, lesson_id, out_dir = sys.argv[i + 1], sys.argv[i + 2], sys.argv[i + 3]
        rows = export_lesson(subject, lesson_id, out_dir)
        print("%s %s：%d 条，%d 字" % (subject, lesson_id, len(rows), sum(r["chars"] for r in rows)))
        return
    if "--write-spoken" in sys.argv:
        for sub in SUBJECTS:
            doc, _ = build(sub)
            print("%s：念法 %d 条 → apps/%s/assets/narration/%s/spoken.json" % (sub, write_spoken(sub, doc), sub, sub))
        return
    if "--audio" in sys.argv:
        # --complete：每条都必须有音频（批量配完后用）；默认只查错（过期、无文件、多余、超 300 KB）
        complete = "--complete" in sys.argv
        bad = 0
        for sub in SUBJECTS:
            doc, _ = build(sub)
            r = audio_report(sub, doc)
            total = doc["count"]
            if not r["has_manifest"]:
                print("%s：还没有配音清单，%d 条全部缺音频（朗读时退回浏览器语音）" % (sub, total))
                bad += total if complete else 0
                continue
            print("%s：共 %d 条，已配音 %d，缺音频 %d，文字改了音频没更新 %d，清单指到不存在的文件 %d" % (
                sub, total, total - len(r["missing"]), len(r["missing"]), len(r["stale"]), len(r["nofile"])))
            for k in ("stale", "nofile"):
                for f in r[k]:
                    print("  [%s] %s" % ({"stale": "过期", "nofile": "无文件"}[k], f))
            for k, name in (("extra", "多余文件"), ("big", "超 300 KB 请拆屏")):
                for f in r[k]:
                    print("  [%s] %s" % (name, f))
            bad += len(r["stale"]) + len(r["nofile"]) + len(r["extra"]) + len(r["big"])
            if complete:
                bad += len(r["missing"])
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
            for it in doc["items"]:
                bad_parts = variable_unit_violations(it["spoken"])
                if bad_parts:
                    print("[变量读成单位] %s %s：%s" % (sub, it["where"][0], "；".join(bad_parts)))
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
