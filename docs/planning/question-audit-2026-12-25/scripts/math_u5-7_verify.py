# 数学第 5-7 单元题库全量脚本核对：python3 -I math_u5-7_verify.py
import json, glob, os, re, collections
from fractions import Fraction
D = '/home/user/lelexue/apps/math/assets/pep/g3a/data/'
files = sorted(glob.glob(D + 'math-g3-unit0[567]*.json'))
issues = []
def bad(f, i, msg): issues.append((os.path.basename(f), i, msg))

def num(s):
    s = s.replace('−', '-').replace(' ', '')
    m = re.fullmatch(r'(-?\d+)/(\d+)', s)
    if m:
        if int(m.group(2)) == 0: return None
        return Fraction(int(m.group(1)), int(m.group(2)))
    m = re.fullmatch(r'(-?\d+)', s)
    return Fraction(int(m.group(1))) if m else None

def pyexpr(s):
    s = s.replace('×', '*').replace('÷', '/').replace('−', '-').replace('（', '(').replace('）', ')')
    return s

def ev(expr):
    # 分数/整数混合表达式，/ 作除号，分数先转 Fraction
    e = pyexpr(expr).strip()
    if not re.fullmatch(r'[\d\s+\-*/().]+', e): return None
    # 把 a/b 形式的分数（两侧都是裸整数且前后无运算符）无法区分与除号，所以只对整数式使用
    try:
        return eval(re.sub(r'(\d+)', r'Fraction(\1)', e))
    except Exception:
        return None

dist = collections.defaultdict(collections.Counter)
stems = collections.defaultdict(list)
total = 0
for f in files:
    d = json.load(open(f)); items = d.get('items') or d.get('candidates')
    b = os.path.basename(f)
    ids = set()
    for n, it in enumerate(items):
        total += 1
        iid = it.get('id', n)
        if iid in ids: bad(f, iid, 'id 重复')
        ids.add(iid)
        if 'stem' not in it: continue
        opts = [o['text'] for o in it['options']]
        a = it['answer']['index']
        st = it['stem']['text']; ex = it['explanation']['text']
        if not (0 <= a < len(opts)): bad(f, iid, '答案下标越界')
        if len(set(opts)) != len(opts): bad(f, iid, '选项重复')
        dist[b][a] += 1
        stems[re.sub(r'\s+', '', st)].append((b, iid))
        for o in opts:
            if re.search(r'/0$', o.replace(' ', '')) : bad(f, iid, f'选项含分母 0：{o}')
            if re.match(r'^-\d', o): bad(f, iid, f'选项为负数：{o}')
        ans = opts[a]
        # 1) 题干纯算式
        m = re.match(r'^\s*([\d\s+\-−×÷()（）]+?)\s*=\s*[？?]\s*$', st)
        if m:
            v = ev(m.group(1))
            if v is not None and num(ans) is not None and v != num(ans): bad(f, iid, f'算式 {m.group(1)} = {v}，答案选项 {ans}')
            if v is not None:
                hits = [o for o in opts if num(o) is not None and num(o) == v]
                if len(hits) != 1: bad(f, iid, f'算式值 {v} 在选项中出现 {len(hits)} 次')
        # 2) 题干 "算式 ..."
        m = re.search(r'算式\s*([\d\s+\-−×÷()（）]+)$', st)
        if m:
            v = ev(m.group(1))
            if v is not None:
                if num(re.sub(r'[^\d/\-]', '', ans)) != v: bad(f, iid, f'算式 {m.group(1)} = {v}，答案选项 {ans}')
        # 3) 分数加减题干 a/b ± c/d = ？
        m = re.match(r'^\s*(\d+/\d+|\d+)\s*([+−-])\s*(\d+/\d+)\s*=\s*[？?]', st)
        if m:
            x = num(m.group(1)); y = num(m.group(3))
            v = x + y if m.group(2) == '+' else x - y
            an = num(ans)
            if an != v: bad(f, iid, f'分数式值 {v}，答案选项 {ans}')
        # 4) 解析里所有 "a op b = c" 整数链重算
        for mm in re.finditer(r'(\d+(?:\s*[+−×÷\-]\s*\d+)+)\s*=\s*(\d+)(?!\s*/)', ex):
            v = ev(mm.group(1))
            if v is not None and v != int(mm.group(2)) and not re.search(r'/\s*\d', mm.group(0)):
                bad(f, iid, f'解析算式错：{mm.group(0)}（应 {v}）')
        # 5) 解析分数链
        for mm in re.finditer(r'(\d+)/(\d+)\s*([+−])\s*(\d+)/(\d+)\s*=\s*(\d+)/(\d+)', ex):
            x = Fraction(int(mm.group(1)), int(mm.group(2))); y = Fraction(int(mm.group(4)), int(mm.group(5)))
            if mm.group(2) == mm.group(5):
                r = (int(mm.group(1)) + int(mm.group(4))) if mm.group(3) == '+' else (int(mm.group(1)) - int(mm.group(4)))
                if r != int(mm.group(6)) or mm.group(7) != mm.group(2): bad(f, iid, f'解析分数式错：{mm.group(0)}')
        # 6) 答案数字应出现在解析中（数值型答案）
        an = re.findall(r'\d+/\d+|\d+', ans)
        if an and not all(x in ex.replace(' ', '') or x in re.sub(r'\s', '', ex) for x in an[:1]):
            # 仅提示，不算错
            pass
# 位置分布
print('== 正确答案位置分布 ==')
allc = collections.Counter()
for b, c in dist.items():
    allc.update(c)
    print(b, dict(sorted(c.items())), 'n=', sum(c.values()))
print('合计', dict(sorted(allc.items())))
# 重复题干
print('== 重复题干 ==')
for k, v in stems.items():
    if len(v) > 1: print(v, k[:40])
print('== 问题 ==')
for x in issues: print(x)
print('总条目数（含游戏条目）', total)

# --- 游戏类 ---
def load(n): return json.load(open(D + n))['items']
# line_clear：块能否恰好填满各行
def lc_ok(rows, pieces):
    pieces = sorted(pieces, reverse=True)
    def go(rs, ps):
        if not ps: return all(r == 0 for r in rs)
        p = ps[0]
        for i, r in enumerate(rs):
            if r >= p:
                rs2 = rs[:]; rs2[i] -= p
                if go(rs2, ps[1:]): return True
        return False
    return sum(rows) == sum(pieces) and go(list(rows), pieces)
for n in ('math-g3-unit06-line-clear-items.json', 'math-g3-unit07-line-clear-items.json'):
    for it in load(n): print(n, it['id'], 'line_clear 可解' if lc_ok(it['rows'], it['pieces']) else 'line_clear 不可解!!')
# sum_pick：solution 各组之和 = target 且相邻、互不重叠
for n in ('math-g3-unit06-sum-pick-items.json', 'math-g3-unit07-sum-pick-items.json'):
    for it in load(n):
        rows = it['rows']; seen = set(); ok = True
        for r1, c1, r2, c2 in it['solution']:
            cells = [(r, c) for r in range(r1, r2 + 1) for c in range(c1, c2 + 1)]
            s = sum(rows[r][c] for r, c in cells)
            if s != it['target'] or (set(cells) & seen): ok = False
            seen |= set(cells)
        if len(it['solution']) != it['needGroups']: ok = False
        # 全部可能的相邻 2~3 格组合里和为 target 的数量（唯一性提示）
        cnt = 0
        R = len(rows)
        for r in range(R):
            for c in range(len(rows[r])):
                for r2 in range(r, R):
                    for c2 in range(c, len(rows[r])):
                        if (r2 - r) + (c2 - c) in (1, 2) and (r2 == r or c2 == c):
                            if sum(rows[a][b] for a in range(r, r2 + 1) for b in range(c, c2 + 1)) == it['target']: cnt += 1
        print(n, it['id'], 'sum_pick', 'OK' if ok else '错!!', '可选合法组合数', cnt)
# tile
for n in ('math-g3-unit06-tile-items.json', 'math-g3-unit07-tile-items.json'):
    for it in load(n):
        tc = sum(r.count('#') for r in it['target']); pc = sum(r.count('#') for p in it['pieces'] for r in p['shape'])
        print(n, it['id'], 'tile 目标格', tc, '块总格', pc, 'OK' if tc == pc else '错!!')
# B5
for it in load('math-g3-unit06-build-items.json'):
    if it['count'] > it['parts']: print('B5 count>parts', it['id'])
    # 提示/题干中的分数与 parts/count 一致
    m = re.search(r'平均分成 (\d+) 份', it['prompt'])
    if m and int(m.group(1)) != it['parts']: print('B5 份数不一致', it['id'])
    m = re.search(r'摆出 (\d+)/(\d+)', it['prompt'])
    if m and (int(m.group(1)) != it['count'] or int(m.group(2)) != it['parts']): print('B5 分数不一致', it['id'])
    if it['mode'] == 'greater':
        m = re.search(r'比 (\d+)/(\d+) 大', it['prompt'])
        if m and Fraction(int(m.group(1)), int(m.group(2))) * it['parts'] != it['count']: print('B5 greater 阈值不一致', it['id'], it['prompt'], it['count'])
    if it['id'].endswith(('016', '017', '018')): print('B5 计算题', it['id'], it['prompt'], it['count'])
# fraction_ops
for it in load('math-g3-unit06-fraction-ops-items.json'):
    p = it['prompt']; nums = [int(x) for x in re.findall(r'\d+', p)]
    print('fraction_ops', it['id'], it['variant'], it['denominator'], it['a'], it['b'], '结果', it['a'] + it['b'] if 'add' in it['variant'] else it['a'] - it['b'], '题干数', nums)
    if it['a'] not in nums or it['b'] not in nums or it['denominator'] not in nums: print('  题干数字与字段不符!!')
# find_angle：角度类别与目标
for it in load('math-g3-unit05-find-angle-items.json'):
    t = it['target']; ids = [c['id'] for c in it['corners'] if (c['degrees'] == 90 if t == 'right' else c['degrees'] < 90 if t == 'acute' else c['degrees'] > 90)]
    print('find_angle', it['id'], t, '应点', ids, '共', len(it['corners']))
# geometry
for it in load('math-g3-unit05-geometry-items.json'): print('geometry', it['id'], it['targetKind'], it.get('rayDirection'), it['prompt'])
# B6
for it in load('math-g3-unit05-build-items.json'): pass
