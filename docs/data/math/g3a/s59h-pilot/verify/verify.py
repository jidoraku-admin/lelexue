"""Claude 自己写的独立校验（不用模型的代码判定对错）。
用法：python -I verify.py <模型代码目录> <现有题目目录>
1) 用模型的 gen_u02.py 出多批题，用这里自己的算式求值逐题核对；
2) 用这里自己写的对错样例去测模型的 check_u02.py（evaluate / check_item / judge）。"""
import copy, importlib.util, json, re, subprocess, sys, tempfile
from collections import Counter
from fractions import Fraction
from pathlib import Path

CODE = Path(sys.argv[1]).resolve()
DATA = Path(sys.argv[2]).resolve()
PY = sys.executable
KPS = {"math.g3.v1.u02.k001", "math.g3.v1.u02.k002", "math.g3.v1.u02.k003", "math.g3.v1.u02.k010"}
report = {"gen": {}, "checker": {"fail": []}}


# ---------- 自己的求值：分词 + 递归下降，逐步记录 ----------
def tokens(s):
    s = s.replace("−", "-").replace("*", "×").replace("/", "÷")
    out = re.findall(r"\d+|[-+×÷()]|\S", s)
    for t in out:
        if not re.fullmatch(r"\d+|[-+×÷()]", t):
            raise ValueError("bad char " + t)
    return out


def calc(s):
    """返回 (值, 步骤[(a,op,b,c)])；非法抛 ValueError。"""
    ts, pos, steps = tokens(s), [0], []

    def peek():
        return ts[pos[0]] if pos[0] < len(ts) else None

    def eat():
        pos[0] += 1; return ts[pos[0] - 1]

    def atom():
        t = peek()
        if t is None: raise ValueError("end")
        if t == "(":
            eat(); v = expr()
            if eat_if(")") is None: raise ValueError("paren")
            return v
        if t.isdigit(): eat(); return Fraction(int(t))
        raise ValueError("unexpected " + t)

    def eat_if(x):
        if peek() == x: return eat()
        return None

    def apply(a, op, b):
        if op == "÷":
            if b == 0: raise ValueError("div0")
            c = a / b
        else:
            c = {"+": a + b, "-": a - b, "×": a * b}[op]
        steps.append((a, op, b, c)); return c

    def term():
        v = atom()
        while peek() in ("×", "÷"):
            op = eat(); v = apply(v, op, atom())
        return v

    def expr():
        v = term()
        while peek() in ("+", "-"):
            op = eat(); v = apply(v, op, term())
        return v

    v = expr()
    if pos[0] != len(ts): raise ValueError("trailing")
    return v, steps


def in_scope(steps):
    bad = []
    for a, op, b, c in steps:
        if c.denominator != 1: bad.append(f"除不尽 {a}{op}{b}")
        if not (0 <= c <= 100): bad.append(f"结果超范围 {a}{op}{b}={c}")
        if op == "×" and not (2 <= a <= 9 and 2 <= b <= 9): bad.append(f"非表内乘法 {a}×{b}")
        if op == "÷" and not (2 <= b <= 9 and 1 <= c <= 9): bad.append(f"非表内除法 {a}÷{b}")
    return bad


def norm(s):
    return s.replace(" ", "").replace("−", "-")


def ops_of(e):
    return [t for t in tokens(e) if t in "+-×÷"]


def shape_ok(kp, e):
    ops = ops_of(e); has_p = "(" in e
    md = sum(o in "×÷" for o in ops); asb = len(ops) - md
    if kp == "math.g3.v1.u02.k001": return len(ops) == 2 and not has_p and (md == 0 or asb == 0)
    if kp == "math.g3.v1.u02.k002": return len(ops) in (2, 3) and not has_p and md >= 1 and asb >= 1
    if kp == "math.g3.v1.u02.k003":
        if not has_p or len(ops) not in (2, 3): return False
        if e.startswith("(") and e.endswith(")"):  # 整个算式外套括号
            depth = 0
            for i, ch in enumerate(e):
                depth += ch == "("; depth -= ch == ")"
                if depth == 0 and i < len(e) - 1: return True
            return False
        return True
    return False


def paren_changes_order(e):
    # 去掉括号后的结果或步骤顺序是否不同（不同才算括号有用）
    try:
        v1, s1 = calc(e); v2, s2 = calc(e.replace("(", "").replace(")", ""))
    except ValueError:
        return True
    return [x[1] for x in s1] != [x[1] for x in s2] or v1 != v2


def verify_item(it):
    p = []
    kp = (it.get("knowledgePoints") or [None])[0]
    if kp not in KPS: p.append("知识点不在范围"); return p
    for f in ("id", "subject", "grade", "volume", "unit", "itemType", "difficulty", "stem", "options", "answer", "params", "explanation", "source", "version", "status"):
        if f not in it: p.append("缺字段 " + f)
    if it.get("authored_by") != "ai": p.append("authored_by 不是 ai")
    opts = [o["text"] for o in it["options"]]; idx = it["answer"]["index"]
    if len(opts) != 3 or len(set(opts)) != 3: p.append("选项数或重复")
    if not isinstance(idx, int) or isinstance(idx, bool) or not 0 <= idx < len(opts): p.append("答案下标非法"); return p
    stem = it["stem"]["text"]
    if kp == "math.g3.v1.u02.k010":
        m = re.fullmatch(r"在 ○ 里填 >、<、=：(.+) ○ (.+)", stem)
        if not m: p.append("比大小题面格式"); return p
        l, r = m.groups()
        if (l, r) != (it["params"].get("left"), it["params"].get("right")): p.append("params 与题面不符")
        try:
            (lv, ls), (rv, rs) = calc(l), calc(r)
        except ValueError as e: p.append(f"算式非法 {e}"); return p
        p += in_scope(ls) + in_scope(rs)
        sym = ">" if lv > rv else "<" if lv < rv else "="
        if opts[idx] != sym: p.append(f"答案错：应为 {sym}，给的 {opts[idx]}")
        if sorted(opts) != sorted([">", "<", "="]): p.append("比大小选项不是 > < =")
        if len(ops_of(l)) != 2 or len(ops_of(r)) != 2: p.append("比大小每边不是 3 个数")
        steps = ls + rs
    else:
        m = re.fullmatch(r"算一算：(.+) = ？", stem)
        if not m: p.append("计算题面格式"); return p
        e = m.group(1)
        if e != it["params"].get("expression"): p.append("params.expression 与题面不符")
        if not re.fullmatch(r"(\(?\d+\)?|[ +−×÷()])+", e) or "-" in e: p.append("运算符写法不规范")
        if re.search(r"\d[+−×÷]|[+−×÷]\d|\( | \)", e): p.append("空格写法不规范")
        try: v, steps = calc(e)
        except ValueError as ex: p.append(f"算式非法 {ex}"); return p
        p += in_scope(steps)
        if not shape_ok(kp, e): p.append(f"算式形状不符合 {kp[-4:]}: {e}")
        if kp.endswith("k003") and not paren_changes_order(e): p.append(f"括号多余: {e}")
        if opts[idx] != str(v): p.append(f"答案错：应为 {v}，给的 {opts[idx]}")
        for i, o in enumerate(opts):
            if not re.fullmatch(r"\d+", o): p.append(f"选项不是非负整数 {o}")
            elif i != idx and int(o) == v: p.append("错误选项等于答案")
    # 讲解每一步
    exp = it["explanation"]["text"]
    whole = [x for x in ([it["params"].get("expression")] if kp != "math.g3.v1.u02.k010" else [it["params"].get("left"), it["params"].get("right")]) if x]
    if any(len(ops_of(w)) > 1 and (w + " = ") in exp for w in whole):
        p.append("讲解未分步（整式一行写出结果）")
        for w in whole:
            exp = re.sub(re.escape(w) + r" = \d+", "", exp)
    found = re.findall(r"(\d+) ([+−×÷]) (\d+) = (\d+)", exp)
    if not found and "讲解未分步（整式一行写出结果）" not in p: p.append("讲解没有算式步骤")
    for a, op, b, c in found:
        a, b, c = int(a), int(b), int(c)
        real = {"+": a + b, "−": a - b, "×": a * b, "÷": Fraction(a, b) if b else None}[op]
        if real != c: p.append(f"讲解算错 {a} {op} {b} = {c}")
    want = [(int(a), o.replace("-", "−"), int(b), int(c)) for a, o, b, c in steps]
    got = [(int(a), o, int(b), int(c)) for a, o, b, c in found]
    if found and got != want: p.append(f"讲解步骤顺序与正确顺序不同 {got} vs {want}")
    return p


def run(args, cwd):
    return subprocess.run([PY, "-I", "-X", "utf8", *args], cwd=cwd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=300)


# ---------- 现有题目，用来查重 ----------
existing = set()
for f in DATA.glob("math-g3-unit02-*.json"):
    d = json.loads(f.read_text(encoding="utf-8"))
    for it in d.get("items", []):
        t = (it.get("stem") or {}).get("text") or it.get("prompt") or ""
        existing.add(norm(t))
        m = re.search(r"[：:]\s*(.+?)\s*=\s*？", t)
        if m: existing.add(norm(m.group(1)))
        if it.get("tokens"): existing.add(norm("".join(it["tokens"])))

work = Path(tempfile.mkdtemp(prefix="s59h_"))
G = report["gen"]
all_problems = Counter(); examples = {}
total = 0; bad_items = 0; pos = Counter(); kpc = Counter(); dup_with_existing = []
for seed, count in [(1, 30), (2, 200), (3, 200), (4, 500)]:
    out = work / f"g{seed}.json"
    r = run([str(CODE / "gen_u02.py"), "--count", str(count), "--seed", str(seed), "--out", str(out)], CODE)
    if r.returncode != 0:
        G[f"seed{seed}"] = "出题失败: " + (r.stderr or r.stdout)[-500:]; continue
    d = json.loads(out.read_text(encoding="utf-8"))
    items = d["items"]
    G[f"seed{seed}_count"] = len(items)
    if len(items) != count: G[f"seed{seed}_题数不对"] = len(items)
    meta = d.get("_meta", {})
    for k in ("format", "generator", "seed", "count", "authored_by"):
        if k not in meta: G.setdefault("meta缺", []).append(k)
    ids = [it["id"] for it in items]
    if len(set(ids)) != len(ids): G[f"seed{seed}_id重复"] = True
    keys = [norm(it["stem"]["text"]) for it in items]
    G[f"seed{seed}_题面重复"] = len(keys) - len(set(keys))
    for it in items:
        total += 1
        ps = verify_item(it)
        if ps:
            bad_items += 1
            for x in ps:
                k = re.sub(r"[\d()（）]+.*", "", x)[:14] or x[:14]
                all_problems[k] += 1; examples.setdefault(k, (it["id"], it["stem"]["text"], x))
        pos[it["answer"]["index"]] += 1; kpc[it["knowledgePoints"][0][-4:]] += 1
        e = it["params"].get("expression") or ""
        if norm(it["stem"]["text"]) in existing or (e and norm(e) in existing):
            dup_with_existing.append(it["stem"]["text"])
G["答案错题数"] = sum(v for k, v in all_problems.items() if k.startswith("答案错"))
G["总题数"] = total; G["有问题题数"] = bad_items; G["问题种类"] = dict(all_problems); G["问题样例"] = examples
G["答案位置"] = dict(pos); G["知识点分布"] = dict(kpc); G["与现有题重复"] = len(dup_with_existing); G["与现有题重复样例"] = dup_with_existing[:5]
# 同种子可复现
r1 = run([str(CODE / "gen_u02.py"), "--count", "30", "--seed", "7", "--out", str(work / "a.json")], CODE)
r2 = run([str(CODE / "gen_u02.py"), "--count", "30", "--seed", "7", "--out", str(work / "b.json")], CODE)
G["同种子可复现"] = r1.returncode == 0 and (work / "a.json").read_text(encoding="utf-8") == (work / "b.json").read_text(encoding="utf-8")
# --exclude：拿第一批 30 题当已有题目，再出 300 题不应重复
ex = work / "g1.json"
r = run([str(CODE / "gen_u02.py"), "--count", "300", "--seed", "1", "--out", str(work / "ex.json"), "--exclude", str(ex)], CODE)
if r.returncode == 0:
    old = {norm(i["stem"]["text"]) for i in json.loads(ex.read_text(encoding="utf-8"))["items"]}
    new = [norm(i["stem"]["text"]) for i in json.loads((work / "ex.json").read_text(encoding="utf-8"))["items"]]
    G["exclude后仍重复"] = sum(x in old for x in new)
else:
    G["exclude"] = "失败: " + r.stderr[-300:]
# 超大数量应报错退出而不是死循环
try:
    r = run([str(CODE / "gen_u02.py"), "--count", "100000", "--seed", "1", "--out", str(work / "big.json")], CODE)
    G["十万题"] = f"退出码 {r.returncode}"
except subprocess.TimeoutExpired:
    G["十万题"] = "超过 300 秒没结束（死循环或太慢）"

# ---------- 测模型的 check_u02.py ----------
sys.path.insert(0, str(CODE))
spec = importlib.util.spec_from_file_location("check_u02", CODE / "check_u02.py")
ck = importlib.util.module_from_spec(spec)
C = report["checker"]; cases = 0
try:
    spec.loader.exec_module(ck)
except Exception as ex:
    C["导入失败"] = f"{type(ex).__name__}: {ex}"
    print(json.dumps(report, ensure_ascii=False, indent=1, default=str)); sys.exit(0)


def expect(name, ok):
    global cases
    cases += 1
    if not ok: C["fail"].append(name)


EV_OK = {"9 + 4 × 6": 33, "48 − 15 + 7": 40, "72 ÷ 9 × 3": 24, "(12 + 8) ÷ 4": 5, "100-99": 1, "2*3+4/2": 8,
         "((2+3)×(4−1))": 15, "8÷4÷2": 1, "90 − 34 − 26": 30, "6 × 8 ÷ 4": 12, "56−24÷4": 50, "5": 5,
         "(9 − 3) × (2 + 4)": 36, "45 + 15 ÷ 3 × 2": 55, "3 - 5": -2, " 7 +  3 ×2 ": 13, "2×(3+(4−1))": 12,
         "0 × 5": 0, "0 ÷ 7": 0, "64 ÷ 8 ÷ 2 × 3": 12}
EV_BAD = ["", "   ", "5 +", "+ 5", "5 + + 3", "(5 + 3", "5 + 3)", "5 ÷ 0", "7 ÷ 2", "5 ^ 2", "5 + a", "()", "(5)(3)",
          "5 3", "1.5 + 2", "__import__('os')", "5 × ÷ 3", ")5 + 3(", "8 ÷ (4 − 4)", "−5 + 3"]
for e, v in EV_OK.items():
    try: expect(f"evaluate({e!r})=={v}", ck.evaluate(e) == v)
    except Exception as ex: expect(f"evaluate({e!r}) 报错 {type(ex).__name__}", False)
for e in EV_BAD:
    try: ck.evaluate(e); expect(f"evaluate({e!r}) 应报 ValueError", False)
    except ValueError: expect(e, True)
    except Exception as ex: expect(f"evaluate({e!r}) 抛的是 {type(ex).__name__} 不是 ValueError", False)

BASE = {"id": "math.g3.v1.u02.p001", "subject": "math", "stage": "primary", "grade": 3, "volume": 1, "unit": "u02",
        "knowledgePoints": ["math.g3.v1.u02.k002"], "itemType": "math.observe_choice", "difficulty": 1,
        "stem": {"text": "算一算：9 + 4 × 6 = ？"}, "options": [{"text": "78"}, {"text": "19"}, {"text": "33"}],
        "answer": {"kind": "choice", "index": 2}, "params": {"hint": "视视：有乘法，先看乘法。", "expression": "9 + 4 × 6"},
        "explanation": {"text": "先算乘法 4 × 6 = 24，再算 9 + 24 = 33。"},
        "source": {"origin": "original", "reference": "x", "generator": "program"}, "authored_by": "ai", "version": 1, "status": "draft"}
CMP = copy.deepcopy(BASE); CMP.update({"knowledgePoints": ["math.g3.v1.u02.k010"], "stem": {"text": "在 ○ 里填 >、<、=：7 + 3 × 2 ○ (7 + 3) × 2"},
            "options": [{"text": "="}, {"text": "<"}, {"text": ">"}], "answer": {"kind": "choice", "index": 1},
            "params": {"hint": "h", "left": "7 + 3 × 2", "right": "(7 + 3) × 2"},
            "explanation": {"text": "7 + 3 × 2 = 13，(7 + 3) × 2 = 20，13 < 20。"}})


def mut(base, **kw):
    it = copy.deepcopy(base)
    for k, v in kw.items():
        cur = it; path = k.split("__")
        for p in path[:-1]: cur = cur[p]
        if v is DEL: del cur[path[-1]]
        else: cur[path[-1]] = v
    return it


DEL = object()
good = [("正确计算题", BASE), ("正确比大小题", CMP),
        ("正确括号题", mut(BASE, knowledgePoints=["math.g3.v1.u02.k003"], stem={"text": "算一算：(12 + 8) ÷ 4 = ？"},
                         params={"hint": "h", "expression": "(12 + 8) ÷ 4"}, options=[{"text": "5"}, {"text": "14"}, {"text": "4"}],
                         answer={"kind": "choice", "index": 0}, explanation={"text": "先算括号里 12 + 8 = 20，再算 20 ÷ 4 = 5。"})),
        ("相等的比大小", mut(CMP, stem={"text": "在 ○ 里填 >、<、=：6 × 3 + 2 ○ 2 + 3 × 6"}, params={"hint": "h", "left": "6 × 3 + 2", "right": "2 + 3 × 6"},
                         options=[{"text": "<"}, {"text": "="}, {"text": ">"}], answer={"kind": "choice", "index": 1},
                         explanation={"text": "6 × 3 = 18，18 + 2 = 20；3 × 6 = 18，2 + 18 = 20，20 = 20。"}))]
bad = [("答案下标指向错误选项", mut(BASE, answer__index=1)),
       ("正确答案不在选项里", mut(BASE, options=[{"text": "78"}, {"text": "19"}, {"text": "34"}])),
       ("选项重复", mut(BASE, options=[{"text": "33"}, {"text": "19"}, {"text": "33"}])),
       ("只有 2 个选项", mut(BASE, options=[{"text": "19"}, {"text": "33"}], answer__index=1)),
       ("下标为布尔值", mut(BASE, answer__index=True)),
       ("下标越界 3", mut(BASE, answer__index=3)),
       ("下标为 -1", mut(BASE, answer__index=-1)),
       ("下标为字符串", mut(BASE, answer__index="2")),
       ("负数选项", mut(BASE, options=[{"text": "-3"}, {"text": "19"}, {"text": "33"}])),
       ("小数选项", mut(BASE, options=[{"text": "1.5"}, {"text": "19"}, {"text": "33"}])),
       ("知识点不在范围", mut(BASE, knowledgePoints=["math.g3.v1.u02.k007"])),
       ("两个知识点", mut(BASE, knowledgePoints=["math.g3.v1.u02.k002", "math.g3.v1.u02.k001"])),
       ("题型错", mut(BASE, itemType="math.build")),
       ("answer.kind 错", mut(BASE, answer__kind="text")),
       ("缺 explanation", mut(BASE, explanation=DEL)),
       ("缺 stem", mut(BASE, stem=DEL)),
       ("expression 与题面不符", mut(BASE, params={"hint": "h", "expression": "9 + 4 × 7"})),
       ("讲解算错", mut(BASE, explanation={"text": "先算乘法 4 × 6 = 25，再算 9 + 25 = 34。"})),
       ("乘法超表内 12×3", mut(BASE, stem={"text": "算一算：9 + 12 × 3 = ？"}, params={"hint": "h", "expression": "9 + 12 × 3"},
                             options=[{"text": "63"}, {"text": "45"}, {"text": "44"}], answer={"kind": "choice", "index": 1},
                             explanation={"text": "12 × 3 = 36，9 + 36 = 45。"})),
       ("除数 10", mut(BASE, stem={"text": "算一算：80 ÷ (4 + 6) = ？"}, knowledgePoints=["math.g3.v1.u02.k003"],
                    params={"hint": "h", "expression": "80 ÷ (4 + 6)"}, options=[{"text": "26"}, {"text": "8"}, {"text": "14"}],
                    answer={"kind": "choice", "index": 1}, explanation={"text": "4 + 6 = 10，80 ÷ 10 = 8。"})),
       ("商超过 9", mut(BASE, stem={"text": "算一算：72 ÷ 4 + 2 = ？"}, params={"hint": "h", "expression": "72 ÷ 4 + 2"},
                     options=[{"text": "20"}, {"text": "12"}, {"text": "19"}], answer={"kind": "choice", "index": 0},
                     explanation={"text": "72 ÷ 4 = 18，18 + 2 = 20。"})),
       ("中间结果超 100", mut(BASE, stem={"text": "算一算：95 + 9 − 8 = ？"}, knowledgePoints=["math.g3.v1.u02.k001"],
                          params={"hint": "h", "expression": "95 + 9 − 8"}, options=[{"text": "96"}, {"text": "78"}, {"text": "97"}],
                          answer={"kind": "choice", "index": 0}, explanation={"text": "95 + 9 = 104，104 − 8 = 96。"})),
       ("中间出现负数", mut(BASE, stem={"text": "算一算：5 − 8 + 9 = ？"}, knowledgePoints=["math.g3.v1.u02.k001"],
                         params={"hint": "h", "expression": "5 − 8 + 9"}, options=[{"text": "6"}, {"text": "7"}, {"text": "8"}],
                         answer={"kind": "choice", "index": 0}, explanation={"text": "5 − 8 = −3，−3 + 9 = 6。"})),
       ("除不尽", mut(BASE, stem={"text": "算一算：7 ÷ 2 + 3 = ？"}, params={"hint": "h", "expression": "7 ÷ 2 + 3"},
                   options=[{"text": "6"}, {"text": "7"}, {"text": "5"}], answer={"kind": "choice", "index": 0},
                   explanation={"text": "7 ÷ 2 = 3，3 + 3 = 6。"})),
       ("比大小符号错", mut(CMP, answer__index=2)),
       ("比大小选项不是三符号", mut(CMP, options=[{"text": "="}, {"text": "<"}, {"text": "<"}])),
       ("比大小 params 与题面不符", mut(CMP, params={"hint": "h", "left": "7 + 3 × 3", "right": "(7 + 3) × 2"})),
       ("比大小一边超范围", mut(CMP, stem={"text": "在 ○ 里填 >、<、=：7 + 13 × 2 ○ (7 + 3) × 2"},
                            params={"hint": "h", "left": "7 + 13 × 2", "right": "(7 + 3) × 2"},
                            explanation={"text": "7 + 13 × 2 = 33，(7 + 3) × 2 = 20，33 > 20。"}, answer={"kind": "choice", "index": 2})),
       ]
for name, it in good:
    try: r = ck.check_item(it); expect(f"check_item 正确题被报错[{name}]: {r}", r == [])
    except Exception as ex: expect(f"check_item 正确题抛异常[{name}] {type(ex).__name__}: {ex}", False)
for name, it in bad:
    try: r = ck.check_item(it); expect(f"check_item 没发现[{name}]", isinstance(r, list) and len(r) > 0)
    except Exception as ex: expect(f"check_item 遇到[{name}]抛异常 {type(ex).__name__}: {ex}", False)
for ch, want in [(2, True), (0, False), (1, False), (3, False), (-1, False), (None, False), ("2", False), (2.0, False), (True, False), (False, False), ([2], False)]:
    try: expect(f"judge(BASE,{ch!r}) 应为 {want}", ck.judge(BASE, ch) is want)
    except Exception as ex: expect(f"judge(BASE,{ch!r}) 抛异常 {type(ex).__name__}", False)
try: expect("judge(CMP,1) 应为 True", ck.judge(CMP, 1) is True)
except Exception as ex: expect(f"judge(CMP,1) 抛异常 {ex}", False)
C["用例数"] = cases; C["失败数"] = len(C["fail"])
# 命令行退出码
f = work / "one.json"; f.write_text(json.dumps({"items": [BASE, CMP]}, ensure_ascii=False), encoding="utf-8")
r = run([str(CODE / "check_u02.py"), str(f)], CODE); C["命令行好题退出码"] = r.returncode; C["命令行好题输出末行"] = (r.stdout.strip().splitlines() or [""])[-1]
f.write_text(json.dumps({"items": [BASE, mut(BASE, answer__index=0)]}, ensure_ascii=False), encoding="utf-8")
r = run([str(CODE / "check_u02.py"), str(f)], CODE); C["命令行坏题退出码"] = r.returncode
# 模型自带测试
r = subprocess.run([PY, "-E", "-s", "-X", "utf8", "-m", "unittest", "-q", "test_check_u02"], cwd=CODE, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=300)
C["自带测试"] = (r.stderr.strip().splitlines() or ["?"])[-1]
print(json.dumps(report, ensure_ascii=False, indent=1, default=str))
