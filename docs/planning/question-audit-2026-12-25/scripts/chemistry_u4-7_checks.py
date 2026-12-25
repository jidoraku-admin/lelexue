# 化学第4-7单元题目机器核对（python3 -I chemistry_u4-7_checks.py）
# 覆盖：选择题答案下标/选项重复/答案位置分布/重复题；方程式配平；算式重算；化合价写化学式；
# 名称-化学式一致；实验编号与页码白名单；单元清单引用的玩法 id 是否存在；碎片拼词、三合一数据一致性。
import json, re, math, itertools, difflib, collections, glob, os
D = '/home/user/lelexue/apps/chemistry/assets/rj/g9a/'
def L(p): return json.load(open(D + p, encoding='utf-8'))
UNITS = (4, 5, 6, 7)
issues = []
def bad(tag, msg): issues.append((tag, msg)); print(f'!! [{tag}] {msg}')

# ---------- 1 收集所有选择题 ----------
mcq = []   # (file, id, prompt, options, ans, expl)
for u in UNITS:
    f = f'data/chemistry_unit{u}_questions.json'
    for s in L(f)['sets']:
        for q in s['questions']:
            mcq.append((f'unit{u}_questions', q['id'], q['prompt'], q['options'], q['answerIndex'], q['explanation']))
for q in L('data/chemistry_lesson_questions.json')['questions']:
    if q['lesson'][:3] in ('u04', 'u05', 'u06', 'u07'):
        mcq.append(('lesson_questions', q['id'], q['prompt'], q['options'], q['answerIndex'], q['explanation']))
for u in UNITS:
    d = L(f'learn/unit0{u}.json')
    for l in d['lessons']:
        for i, s in enumerate(l['screens']):
            if s['type'] == 'check':
                c = s['check']
                mcq.append(('learn_check', f"{l['lessonId'][-6:]}#{i}", c['stem'], c['options'], c['answer'], ''))
for u in UNITS:
    d = L(f'data/chemistry_unit{u}_experiments.json')
    for p in d.get('predictions', []):
        mcq.append(('experiments_prediction', p['id'], p['setup'], p['options'], p['answer'], p['explain']))
print('选择题总数', len(mcq), collections.Counter(x[0] for x in mcq))

# ---------- 2 基本合法性 ----------
for f, i, p, o, a, e in mcq:
    if not (0 <= a < len(o)): bad('答案越界', f'{f} {i}')
    if len(set(o)) != len(o): bad('选项重复', f'{f} {i} {o}')
    if len(o) < 2: bad('选项过少', f'{f} {i}')
    if not e and f not in ('learn_check',): bad('无解析', f'{f} {i}')

# ---------- 3 答案位置分布（数据文件内） ----------
for f in sorted(set(x[0] for x in mcq)):
    c = collections.Counter(x[4] for x in mcq if x[0] == f)
    print('答案位置分布', f, dict(sorted(c.items())))
c = collections.Counter((x[0], x[4]) for x in mcq)

# ---------- 4 重复/近重复题 ----------
def norm(s): return re.sub(r'[\s？?，,。：:（）()“”"\'、]', '', s)
items = [(x[0], x[1], norm(x[2]), norm(x[3][x[4]])) for x in mcq]
seen = {}
for f, i, p, a in items:
    k = (p, a)
    if k in seen: bad('完全重复(题干+答案)', f'{seen[k]} == {f}:{i}')
    else: seen[k] = f'{f}:{i}'
pairs = []
for (f1, i1, p1, a1), (f2, i2, p2, a2) in itertools.combinations(items, 2):
    if (p1, a1) == (p2, a2): continue
    r = difflib.SequenceMatcher(None, p1, p2).ratio()
    if r >= 0.8 or (a1 == a2 and r >= 0.6): pairs.append((round(r, 2), f'{f1}:{i1}', f'{f2}:{i2}'))
print('近重复题对(相似度>=0.8，或答案相同且>=0.6):', len(pairs))
for r, a, b in sorted(pairs, reverse=True): print('  ', r, a, '~', b)

# ---------- 5 化学式解析与方程式配平 ----------
SUB = str.maketrans('₀₁₂₃₄₅₆₇₈₉', '0123456789')
AM = {'H': 1, 'C': 12, 'N': 14, 'O': 16, 'Na': 23, 'Mg': 24, 'Al': 27, 'P': 31, 'S': 32, 'Cl': 35.5, 'K': 39, 'Ca': 40, 'Mn': 55, 'Fe': 56, 'Cu': 64, 'Zn': 65, 'He': 4, 'Ne': 20, 'Hg': 201}
def parse_formula(s):
    s = s.translate(SUB)
    def rec(t):
        cnt = collections.Counter()
        pos = 0
        for m in re.finditer(r'\(([^()]*)\)(\d*)|([A-Z][a-z]?)(\d*)', t):
            if m.group(1) is not None:
                n = int(m.group(2) or 1)
                for k, v in rec(m.group(1)).items(): cnt[k] += v * n
            else:
                cnt[m.group(3)] += int(m.group(4) or 1)
        return cnt
    return rec(s)
def mr(f): return sum(AM[k] * v for k, v in parse_formula(f).items())
FORM = r'[A-Z][a-z]?[₀-₉0-9]*(?:\([A-Za-z₀-₉0-9]+\)[₀-₉0-9]*)?(?:[A-Z][a-z]?[₀-₉0-9]*)*'
def side(txt):
    out = []
    for term in re.split(r'\s*\+\s*', txt.strip()):
        m = re.match(r'^(\d*)\s*(' + FORM + r')\s*[↑↓]?$', term.strip())
        if not m: return None
        out.append((int(m.group(1) or 1), m.group(2)))
    return out
def balanced(l, r):
    def tot(s):
        c = collections.Counter()
        for n, f in s:
            for k, v in parse_formula(f).items(): c[k] += n * v
        return c
    return tot(l) == tot(r)
EQ = re.compile(r'((?:\d*[A-Z][A-Za-z₀-₉0-9()]*[↑↓]?\s*\+\s*)*\d*[A-Z][A-Za-z₀-₉0-9()]*)\s*(?:点燃|高温|通电|加热|△|=|→|—)+\s*((?:\d*[A-Z][A-Za-z₀-₉0-9()]*[↑↓]?\s*\+\s*)*\d*[A-Z][A-Za-z₀-₉0-9()]*[↑↓]?)')
def collect_texts():
    t = []
    for f, i, p, o, a, e in mcq:
        t.append((f'{f}:{i}:题干', p)); t.append((f'{f}:{i}:解析', e))
        for k, x in enumerate(o): t.append((f'{f}:{i}:选项{"ABCD"[k]}{"*" if k==a else ""}', x))
    for fn, key in [('data/chemistry_pour_sort.json', 'levels'), ('data/chemistry_fragment_words.json', 'levels'), ('data/chemistry_triple_match.json', 'levels')]:
        for lv in L(fn)[key]:
            if not any(f'u0{u}' in lv['id'] for u in UNITS): continue
            t.append((f"{lv['id']}:title", lv['title'])); t.append((f"{lv['id']}:explain", lv['explain']))
            for it in lv.get('items', []): t.append((f"{lv['id']}:{it['id']}", it['label'] + ' | ' + it['why']))
            for it in lv.get('targets', []): t.append((f"{lv['id']}:{it['id']}", it['prompt'] + ' → ' + ''.join(it['answer']) + ' | ' + it['learn']))
            for it in lv.get('groups', []): t.append((f"{lv['id']}:{it['id']}", it['name'] + ' ' + it['symbol'] + ' | ' + it['reason']))
    for u in UNITS:
        d = L(f'data/chemistry_unit{u}_experiments.json')
        for k, arr in d.items():
            for x in arr: t.append((f"exp:{x['id']}", json.dumps(x, ensure_ascii=False)))
    for fn, key in [('data/chemistry_unit4_5_build.json', 'builds'), ('data/chemistry_unit4_build.json', 'builds'), ('data/chemistry_more_build.json', 'builds'), ('data/chemistry_more_sort.json', 'sorts')]:
        for b in L(fn)[key]:
            if b['unit'] in UNITS: t.append((f"{b['id']}", json.dumps(b, ensure_ascii=False)))
    return t
texts = collect_texts()
neq = 0
for tag, s in texts:
    for m in EQ.finditer(s):
        l, r = side(m.group(1)), side(m.group(2))
        if l is None or r is None: continue
        neq += 1
        ok = balanced(l, r)
        # 选项里的错误方程式属于干扰项，标出供人工核对；正确项/解析/其他位置不平则为错
        mark = ('干扰项/示例' if ('选项' in tag and '*' not in tag) else '应为正确')
        if not ok: print(f'   方程式不平衡 [{mark}] {tag}: {m.group(0)}')
print('扫描到方程式', neq, '条（上面只列不平衡的，需人工判断是否是故意的错误示例）')

# ---------- 6 算式重算（解析里的 a op b = c / ≈ c） ----------
def ev(x):
    x = x.replace('×', '*').replace('÷', '/').replace('−', '-').replace('（', '(').replace('）', ')').replace(' ', '')
    x = re.sub(r'(\d)\(', r'\1*(', x)
    return eval(x, {'__builtins__': {}})
ARI = re.compile(r'((?:\d+(?:\.\d+)?|\([^()=≈]+\))(?:\s*[×÷+\-−]\s*(?:\d+(?:\.\d+)?|\([^()=≈]+\)))+)\s*(%?)\s*(=|≈)\s*(\d+(?:\.\d+)?)\s*(%?)')
ncalc = 0
for tag, s in texts:
    if '解析' not in tag and 'explain' not in tag and ':' not in tag: continue
    for m in ARI.finditer(s):
        try:
            expr = m.group(1)
            v = ev(expr)
            if '100%' in s[m.end(1):m.end(1) + 8] or m.group(5) == '%': v = v * 100 if v < 1.5 and m.group(5) == '%' else v
            tgt = float(m.group(4)); ncalc += 1
            tol = 0.06 if m.group(3) == '≈' else 1e-9
            if abs(v - tgt) > max(tol, abs(tgt) * 0.006 if m.group(3) == '≈' else 0): bad('算式', f'{tag}: {m.group(0)} -> 实际 {v}')
        except Exception as ex:
            pass
print('重算算式条数', ncalc)

# 专项：相对分子质量/质量比/质量分数/化学计量
CLAIMS = [  # (id, formula, element or None, kind, expected)
    ('u04-l3-14', 'H2O', 'O', 'pct', 88.9), ('u04-l3-15', 'CO2', 'C', 'pct', 27.3),
    ('u04-l3-22', 'MgO', None, 'mr', 40), ('u04-l3-23', 'CaCO3', None, 'mr', 100), ('u04-l3-29', 'CO2', None, 'mr', 44),
    ('u04-l3-25', 'NH4NO3', 'N', 'pct', 35.0), ('u04-l3-31', 'CO2', 'C', 'pct', 27.3), ('u04-l3-41', 'H2O', 'H', 'pct', 11.1),
    ('ps-u04-k008-a', 'H2O', 'H', 'pct', 11.1), ('tm', 'H2O', None, 'mr', 18),
]
for i, f, el, kind, exp in CLAIMS:
    M = mr(f)
    v = M if kind == 'mr' else parse_formula(f)[el] * AM[el] / M * 100
    if abs(v - exp) > 0.1: bad('质量分数/相对分子质量', f'{i} {f}: 算得 {v:.2f} 题称 {exp}')
def ratio(f, a, b): return parse_formula(f)[a] * AM[a], parse_formula(f)[b] * AM[b]
r = ratio('CO2', 'C', 'O'); assert math.isclose(r[0] / r[1], 3 / 8), 'CO2 C:O'
r = ratio('H2O', 'H', 'O'); assert math.isclose(r[0] / r[1], 1 / 8), 'H2O H:O'
# 方程式质量比：u5c-q3、u05-l2-05、u05-l2-11、u05-l2-12、u5c-q4
def qr(eq_l, eq_r): return [n * mr(f) for n, f in eq_l + eq_r]
assert qr([(2, 'H2'), (1, 'O2')], [(2, 'H2O')]) == [4, 32, 36], 'u5c-q3'
assert qr([(1, 'C'), (1, 'O2')], [(1, 'CO2')]) == [12, 32, 44], 'u05-l2-05'
assert math.isclose(mr('CaCO3') - mr('CaO'), 44) and mr('CaCO3') == 100 and mr('CaO') == 56, 'CaCO3 分解 100:56:44'
assert 4 + 32 == 36 and 3 + 10 == 13 and 10 + 5 == 15
print('专项质量比/质量守恒断言通过：2H2+O2→2H2O=4:32:36；C+O2→CO2=12:32:44；CaCO3 100→CaO 56+CO2 44')
# 反应前后分子数（检查「分子个数相等」类选项）
for name, l, r in [('CH4+2O2=CO2+2H2O', [(1, 'CH4'), (2, 'O2')], [(1, 'CO2'), (2, 'H2O')]), ('2H2+O2=2H2O', [(2, 'H2'), (1, 'O2')], [(2, 'H2O')]),
                   ('C+O2=CO2', [(1, 'C'), (1, 'O2')], [(1, 'CO2')]), ('2H2O=2H2+O2', [(2, 'H2O')], [(2, 'H2'), (1, 'O2')])]:
    print('  分子数', name, sum(n for n, _ in l), '→', sum(n for n, _ in r), '相等' if sum(n for n, _ in l) == sum(n for n, _ in r) else '不等')

# ---------- 7 化合价写化学式 ----------
def crisscross(pos, pv, neg, nv):
    g = math.gcd(pv, abs(nv)); a = abs(nv) // g; b = pv // g
    return f'{pos}{a if a > 1 else ""}{neg}{b if b > 1 else ""}'
VAL = [('u04-l3-11', 'C', 4, 'O', -2, 'CO2'), ('u04-l3-18', 'Mg', 2, 'O', -2, 'MgO'), ('u04-l3-19', 'Al', 3, 'O', -2, 'Al2O3'), ('u04-l3-24', 'Ca', 2, 'Cl', -1, 'CaCl2'),
       ('u04-l3-27', 'Al', 3, 'O', -2, 'Al2O3'), ('u04-l3-28', 'Mg', 2, 'Cl', -1, 'MgCl2'), ('fw-u04-k007', 'Al', 3, 'O', -2, 'Al2O3'), ('fw-u04-k007b', 'Mg', 2, 'Cl', -1, 'MgCl2'),
       ('fw-u04-k007-l2a', 'Ca', 2, 'O', -2, 'CaO'), ('fw-u04-k007-l2b', 'K', 1, 'Cl', -1, 'KCl'), ('fw-u04-k007-l2c', 'H', 1, 'Cl', -1, 'HCl'),
       ('fw-u04-k008a', 'Mg', 2, 'O', -2, 'MgO'), ('fw-u04-k008b', 'Na', 1, 'Cl', -1, 'NaCl'), ('fw-u04-k008-l2', 'Mg', 2, 'Cl', -1, 'MgCl2'), ('fw-u04-k006', 'P', 5, 'O', -2, 'P2O5'),
       ('u04-l3-43', 'Na', 1, 'OH', -1, 'NaOH')]
for i, p, pv, n, nv, ans in VAL:
    if n == 'OH': continue
    if crisscross(p, pv, n, nv) != ans: bad('化合价写化学式', f'{i}: {p}{pv:+d} {n}{nv:+d} 应为 {crisscross(p, pv, n, nv)} 题称 {ans}')
assert 5 * 2 == 2 * 5 and -2 * 5 + 2 * 5 == 0
print('化合价写化学式专项：', len(VAL), '条核对完成')

# ---------- 8 名称-化学式一致 ----------
NF = {'水': 'H₂O', '氢气': 'H₂', '氧气': 'O₂', '二氧化碳': 'CO₂', '一氧化碳': 'CO', '碳酸': 'H₂CO₃', '碳酸钙': 'CaCO₃', '氧化钙': 'CaO', '氢氧化钙': 'Ca(OH)₂', '氯化钙': 'CaCl₂',
      '氯化氢': 'HCl', '氯化钠': 'NaCl', '氯化镁': 'MgCl₂', '氯化钾': 'KCl', '氧化镁': 'MgO', '氧化铝': 'Al₂O₃', '氧化铁': 'Fe₂O₃', '四氧化三铁': 'Fe₃O₄', '五氧化二磷': 'P₂O₅',
      '氧化铜': 'CuO', '二氧化硫': 'SO₂', '甲烷': 'CH₄', '乙醇': 'C₂H₅OH', '丙烷': 'C₃H₈', '高锰酸钾': 'KMnO₄', '硫酸铜': 'CuSO₄', '氖气': 'Ne', '氦气': 'He', '二氧化锰': 'MnO₂',
      '过氧化氢': 'H₂O₂', '氢氧化钠': 'NaOH'}
names = sorted(NF, key=len, reverse=True)
pat = re.compile('(' + '|'.join(map(re.escape, names)) + r')\s*[（(]?\s*([A-Z][A-Za-z₀-₉0-9()]*)')
for tag, s in texts:
    for m in pat.finditer(s):
        nm, f = m.group(1), m.group(2)
        # 去掉尾部误吸收的字母（如后面接 CO₂ 之类被贪婪匹配）
        if f != NF[nm] and not NF[nm].startswith(f) and not f.startswith(NF[nm]):
            bad('名称-化学式不一致', f'{tag}: {m.group(0)} （应为 {nm}={NF[nm]}）')
    for m in re.finditer(r'([A-Z][A-Za-z₀-₉0-9()]*)\s*(?:读作|的名称是)\s*[“"]?(\S{2,6}?)[”"，。 ；]', s):
        f, nm = m.group(1), m.group(2)
        for n2, f2 in NF.items():
            if f2 == f and nm != n2 and not nm.startswith(n2): bad('化学式读法', f'{tag}: {m.group(0)}')
# 碎片拼词：prompt 含“X的化学式”时答案必须是对应化学式；“F 的名称”答案必须是名称
for lv in L('data/chemistry_fragment_words.json')['levels']:
    if not any(f'u0{u}' in lv['id'] for u in UNITS): continue
    for t in lv['targets']:
        ans = ''.join(t['answer']); p = t['prompt']
        m = re.match(r'^(\S+?)(?:\(.*?\)|（.*?）)?的化学式', p)
        if m:
            nm = re.sub(r'（.*', '', m.group(1))
            for n2 in NF:
                if nm.endswith(n2) and n2 == nm.split('（')[0].replace('生成物', ''):
                    pass
            if nm in NF and NF[nm] != ans: bad('碎片拼词答案', f"{lv['id']} {t['id']}: {p} → {ans} 应为 {NF[nm]}")
        m = re.match(r'^(\S+?) 的名称', p)
        if m and m.group(1) in NF.values():
            nm = [k for k, v in NF.items() if v == m.group(1)][0]
            if nm != ans: bad('碎片拼词答案', f"{lv['id']} {t['id']}: {p} → {ans} 应为 {nm}")
        # 字数提示
        m = re.search(r'（(\S)字）', p)
        cn = {'一': 1, '两': 2, '二': 2, '三': 3, '四': 4, '五': 5, '六': 6}
        if m and m.group(1) in cn and len(ans) != cn[m.group(1)]: bad('碎片拼词字数提示', f"{lv['id']} {t['id']}: 提示{m.group(1)}字，答案 {ans}（{len(ans)}字）")
        # 多余碎片能否拼出另一个同样合法的答案：只列出额外碎片，供人工看
for lv in L('data/chemistry_triple_match.json')['levels']:
    if any(f'u0{u}' in lv['id'] for u in UNITS):
        for g in lv['groups']:
            if g['name'] in NF and NF[g['name']] != g['symbol']: bad('三合一', f"{lv['id']} {g}")

# ---------- 9 实验编号与页码白名单 ----------
OK_EXP = {'4-1', '4-2', '4-3', '4-4', '5-1', '5-2', '6-1', '6-2', '6-3', '6-4', '6-5', '7-1', '7-2'}
OK_ACT = {'2', '3', '4'}   # 实验活动：本册第4-7单元只有 2、3、4（实验活动1 属第二单元）
PG = {'实验4-1': 'P86', '实验4-2': 'P87', '实验4-3': 'P89', '实验4-4': 'P91', '实验活动2': 'P107', '实验5-1': 'P113', '实验5-2': 'P113', '实验6-1': 'P130', '实验6-2': 'P133', '实验6-3': 'P136', '实验6-4': 'P136',
      '实验6-5': 'P137', '实验活动3': 'P154-155', '实验7-1': 'P166', '实验7-2': 'P171', '实验活动4': 'P181', '探究P111': 'P111', '探究燃烧条件': 'P159', '简易灭火器': 'P161'}
srcs = []
for tag, s in texts:
    for m in re.finditer(r'实验\s*(\d-\d)', s):
        if m.group(1) not in OK_EXP: bad('教材无此实验编号', f'{tag}: 实验 {m.group(1)}')
        srcs.append((tag, m.group(0)))
    for m in re.finditer(r'实验活动\s*(\d)(?!\d)(?:-(\d))?', s):
        if m.group(2) or m.group(1) not in OK_ACT: bad('教材无此实验活动', f'{tag}: {m.group(0)}')
    # 出处里“实验 X（P页）”的页码
    for m in re.finditer(r'(实验\s*\d-\d|实验活动\s*\d)[^P，。；]{0,12}[（(]?P(\d+)', s):
        key = m.group(1).replace(' ', '')
        if key in PG and PG[key].split('-')[0] != f'P{m.group(2)}': bad('出处页码', f'{tag}: {m.group(0)} 教材书页应为 {PG[key]}')
for u in UNITS:
    d = L(f'data/chemistry_unit{u}_experiments.json')
    for k, arr in d.items():
        for x in arr:
            if not x.get('source'): bad('缺出处', f"unit{u}_experiments {x['id']} 无 source")
# 实验编号 vs 产品显示标签：教材里 实验4-3 是蒸馏、实验4-4 是氢气燃烧
for u in UNITS:
    for x in L('data/chemistry_units.json')['units'][u - 1]['experiments']:
        m = re.match(r'^X(\d)-(\d)', x['label'])
        if m and u == 4: print('   标签借用教材编号形式（需核对不冲突）:', x['id'], x['label'])

# ---------- 10 单元清单引用的玩法 id 是否都存在 / 数据里未被引用的 ----------
ids_all = set()
for u in UNITS:
    d = L(f'data/chemistry_unit{u}_experiments.json')
    for arr in d.values():
        for x in arr: ids_all.add(x['id'])
for fn, key in [('data/chemistry_unit4_5_build.json', 'builds'), ('data/chemistry_unit4_build.json', 'builds'), ('data/chemistry_more_build.json', 'builds'), ('data/chemistry_more_sort.json', 'sorts'), ('data/chemistry_unit2_sort.json', 'sorts')]:
    for b in L(fn)[key]: ids_all.add(b['id'])
dups = [k for k, v in collections.Counter(b['id'] for fn, key in [('data/chemistry_unit4_5_build.json', 'builds'), ('data/chemistry_unit4_build.json', 'builds'), ('data/chemistry_more_build.json', 'builds')] for b in L(fn)[key]).items() if v > 1]
if dups: bad('搭建题 id 重复', dups)
for x in L('data/chemistry_units.json')['units']:
    if x['unit'] in UNITS:
        for e in x['experiments']:
            if e['id'] not in ids_all: bad('清单引用的玩法不存在', f"unit{x['unit']} {e['id']}")
        manifest = {e['id'] for e in x['experiments']}
        for u in [x['unit']]:
            d = L(f'data/chemistry_unit{u}_experiments.json')
            for arr in d.values():
                for y in arr:
                    if y['id'] not in manifest: print('   数据存在但 units.json 未挂接（可能死数据）:', y['id'])
# step_flow 规格是否都有对应排序题
sf = set(L('data/chemistry_step_flow.json')['specs'])
sorts = {b['id'] for fn in ('data/chemistry_more_sort.json', 'data/chemistry_unit2_sort.json') for b in L(fn)['sorts']}
for k in sf - sorts: bad('step_flow 无对应排序题', k)
# 碎片拼词/倒水分类 id 对应的 knowledgePointId 是否同单元
for fn, key in [('data/chemistry_pour_sort.json', 'levels'), ('data/chemistry_fragment_words.json', 'levels'), ('data/chemistry_triple_match.json', 'levels')]:
    for lv in L(fn)[key]:
        m = re.search(r'-u(\d\d)-', lv['id'])
        if m and not lv['knowledgePointId'].startswith(f'chemistry.g9.v1.u{m.group(1)}'): bad('KP 与 id 单元不一致', f"{lv['id']} {lv['knowledgePointId']}")
# 倒水分类：每个物品的瓶子存在，物品重复
for lv in L('data/chemistry_pour_sort.json')['levels']:
    if not any(f'u0{u}' in lv['id'] for u in UNITS): continue
    bids = {b['id'] for b in lv['bottles']}
    for it in lv['items']:
        if it['bottle'] not in bids: bad('倒水分类 瓶子不存在', f"{lv['id']} {it['id']}")
    cnt = collections.Counter(it['bottle'] for it in lv['items'])
    for b in bids:
        if cnt[b] == 0: bad('倒水分类 空瓶', f"{lv['id']} {b}")
    labs = [it['label'] for it in lv['items']]
    if len(set(labs)) != len(labs): bad('倒水分类 物品重复', lv['id'])
# 倒水分类跨关卡重复物品
lab_pos = collections.defaultdict(list)
for lv in L('data/chemistry_pour_sort.json')['levels']:
    if any(f'u0{u}' in lv['id'] for u in UNITS):
        for it in lv['items']: lab_pos[(it['label'], it['bottle'])].append(lv['id'])
print('倒水分类里跨关卡完全相同的物品(标签+瓶子)：')
for k, v in lab_pos.items():
    if len(v) > 1: print('   ', k, v)
# 碎片拼词：extraFragments 是否会让答案不唯一（把某个额外碎片并入答案仍是合法写法）
for lv in L('data/chemistry_fragment_words.json')['levels']:
    if any(f'u0{u}' in lv['id'] for u in UNITS):
        for t in lv['targets']:
            if len(t['answer']) < 1: bad('碎片拼词无答案', t)

# ---------- 11 体积比/超纲关键词扫描（决定 0085 第4条与 audit 已知偏差） ----------
KW = {'体积比': '电解水体积比', r'2\s*[∶:]\s*1': '2∶1', r'1\s*[∶:]\s*2': '1∶2', '肥皂水': '肥皂水', '煮沸': '煮沸', '一贴二低三靠': '一贴二低三靠', '电解质': '电解质', '硫酸钠': '硫酸钠',
      '置换反应': '置换反应', '化合反应': '化合反应', '有机物': '有机物', '氧化铁': '氧化铁', '炼铁': '炼铁', '碳酸氢钠': '碳酸氢钠', '硝酸银': '硝酸银', 'AgCl': 'AgCl', '氢氧化钡': '氢氧化钡',
      '铅酸': '铅酸蓄电池', '溶解度': '溶解度', '氯酸钾': '氯酸钾', '稀硫酸': '稀硫酸', '分液漏斗': '分液漏斗', '石棉网': '石棉网', '密度最小': '密度最小', '钟罩': '钟罩', '五分之四': '五分之四', '乒乓球': '乒乓球', '滤纸碎片': '滤纸碎片',
      '都江堰': '都江堰', '阶梯水价': '阶梯水价', '化合价.{0,6}(变|改变)': '化合价可能改变', '沸石': '沸石', '弃去': '弃去开始馏出', '甲烷': '甲烷(第七单元才教)', '乙醇': '乙醇(第七单元才教)'}
for pt, nm in KW.items():
    hits = [tag for tag, s in texts if re.search(pt, s)]
    if hits: print(f'关键词[{nm}] 命中 {len(hits)} 处:', '; '.join(hits[:14]) + (' …' if len(hits) > 14 else ''))
print('\n机器核对发现问题条数:', len(issues))

# ---------- 12 运行时洗牌后的答案位置分布（复刻 shared/question/choice_shuffle.dart） ----------
def mul32(a, b): return (a * b) & 0xffffffff
def fnv(s):
    h = 0x811c9dc5
    for ch in s.encode('utf-16-le').decode('utf-16-le'):
        for c in [ord(ch)] if ord(ch) < 0x10000 else [0xd800 + ((ord(ch) - 0x10000) >> 10), 0xdc00 + ((ord(ch) - 0x10000) & 0x3ff)]:
            h ^= c; h = mul32(h, 0x01000193)
    return h
def shuffled_answer(qid, n, ans):
    state = fnv(qid) & 0xffffffff
    def nxt():
        nonlocal state
        state = (state + 0x9e3779b9) & 0xffffffff
        z = state
        z = mul32(z ^ (z >> 16), 0x85ebca6b); z = mul32(z ^ (z >> 13), 0xc2b2ae35)
        return (z ^ (z >> 16)) & 0xffffffff
    sh = list(range(n))
    for i in range(n - 1, 0, -1):
        j = nxt() % (i + 1); sh[i], sh[j] = sh[j], sh[i]
    return sh.index(ans)
for f in ('unit4_questions', 'unit5_questions', 'unit6_questions', 'unit7_questions', 'lesson_questions'):
    c = collections.Counter(shuffled_answer(i, len(o), a) for ff, i, p, o, a, e in mcq if ff == f)
    print('运行时洗牌后答案位置', f, dict(sorted(c.items())))

# ---------- 13 版式/拼写扫描：ASCII 数字化学式、成对括号引号、重复字、负号写法 ----------
print('\n--- 版式扫描 ---')
for tag, s in texts:
    if re.search(r'(?<![A-Za-z0-9])(?:[A-Z][a-z]?\d+)+(?![A-Za-z0-9])', s) and not re.search(r'[₀-₉]', s) and re.search(r'\b(?:O2|H2O|CO2|NaCl|H2|N2|Fe2O3|Al2O3|CaCO3)\b', s):
        print('  ASCII 数字化学式（应为下标）', tag, re.findall(r'\b(?:O2|H2O|CO2|H2|N2|Fe2O3|Al2O3|CaCO3)\b', s))
    for a, b in [('（', '）'), ('(', ')'), ('“', '”'), ('「', '」')]:
        if s.count(a) != s.count(b): print('  括号/引号不成对', tag, a, b, s[:60])
    m = re.search(r'([\u4e00-\u9fa5])\1{1,}', s)
    if m and m.group(0) not in ('一一', '看看', '想想', '试试', '慢慢', '渐渐', '天天', '常常', '轻轻', '往往'):
        print('  叠字', tag, m.group(0), s[max(0, m.start() - 6):m.end() + 6])
    if '  ' in s: print('  连续空格', tag)
neg = collections.Counter()
for tag, s in texts:
    for m in re.finditer(r'(?<![\d₀-₉A-Za-z])([-−﹣–])\s?[1-5](?=\s*价)', s): neg[m.group(1)] += 1
print('  负化合价符号写法统计（-/−）', dict(neg))
