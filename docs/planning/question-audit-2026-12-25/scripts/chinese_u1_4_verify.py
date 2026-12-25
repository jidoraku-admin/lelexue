# -*- coding: utf-8 -*-
import os; os.makedirs('/tmp/au_chinese_u1_4', exist_ok=True)
"""语文 3 上 第 1–4 单元 题目全量校验（只读）。python3 -I 运行。
基线：docs/planning/textbook-alignment/tools/chinese_tb.py（识字表/写字表/词语表）。
可选：若 /tmp/pyp/lib 有 pypinyin，则用它核对字音（仅提示，多音字以教材为准）。"""
import json, sys, re, difflib, collections, importlib.util, os
R = '/home/user/lelexue/'
A = R + 'apps/chinese/assets/tongbian/g3a/'
spec = importlib.util.spec_from_file_location('tb', R + 'docs/planning/textbook-alignment/tools/chinese_tb.py')
tb = importlib.util.module_from_spec(spec); spec.loader.exec_module(tb)
try:
    sys.path.insert(0, '/tmp/pyp/lib'); from pypinyin import pinyin, Style
    HAVE_PY = True
except Exception:
    HAVE_PY = False
J = lambda f: json.load(open(A + f, encoding='utf8'))
out = []
def P(*a): out.append(' '.join(str(x) for x in a))

LES = {1:[1,2,3],2:[4,5,6,7],3:[8,9,10],4:[11,12,13]}
# 每课可出现的生字：识字表+写字表（+园地字归并到本单元最后一课：u3→10, u4→13）
def lesson_chars(l):
    s = set(tb.REC.get(l, '')) | set(tb.WRI.get(l, ''))
    if l in (8, 10): s |= set(tb.REC['g3']) | set(tb.WRI['g3'])   # 园地字：产品标在 8 或 10 课
    if l in (12, 13): s |= set(tb.REC['g4']) | set(tb.WRI['g4'])  # 园地字：产品标在 12 或 13 课
    return s
def lesson_words(l):
    s = set(tb.WORDS.get(l, '').split())
    if l in (8, 10): s |= set(tb.WORDS['g3'].split())
    if l in (12, 13): s |= set(tb.WORDS['g4'].split())
    return s
unit_chars = {u: set().union(*[lesson_chars(l) for l in ls]) for u, ls in LES.items()}
unit_words = {u: set().union(*[lesson_words(l) for l in ls]) for u, ls in LES.items()}
# 读读记记词（P4/P18 来自 chinese.md；产品学页里读到的组）
DUDU = set('昂扬 昂贵 昂首挺胸 飘扬 表扬 神采飞扬 墙壁 城墙 铜墙铁壁 摇晃 晃动 摇头晃脑 脚印 印章 印刷 凌晨 凌空 盛气凌人 排列 并列 列车 增添 增加 与日俱增'.split())

total = 0
def chk_choice(tag, qid, options, ai, stats):
    global total
    total += 1
    if not (0 <= ai < len(options)): P('!!', tag, qid, 'answerIndex 越界'); return
    if len(set(options)) != len(options): P('!!', tag, qid, '选项重复', options)
    stats[ai] += 1

# ---------- A. unit json ----------
pin_src = collections.defaultdict(dict)   # char -> {source: pinyin}
rad_src = collections.defaultdict(dict)
dups = []
for u in range(1, 5):
    d = J(f'chinese-unit{u}.json')
    P(f'\n=== chinese-unit{u}.json')
    # match
    for p in d['stepA_match']['pairs']:
        total += 1
        pin_src[p['char']][f'match{u}'] = p['pinyin']
        if p['char'] not in lesson_chars(p['lesson']): P('不在本课字表', f'unit{u} match', p['id'], p['char'], 'L', p['lesson'])
    # cardplay
    cp = d['stepB_cardplay']; cards = [cp['start']] + cp['hand']
    for h in cards:
        total += 1
        if h.get('pinyin'): pin_src[h['char']][f'cardplay{u}'] = h['pinyin']
        else: P('缺拼音', f'unit{u} cardplay', h.get('id'), h['char'])
        rad_src[h['char']][f'cardplay{u}'] = h.get('radical')
        if h['char'] not in lesson_chars(h['lesson']): P('不在本课字表', f'unit{u} cardplay', h.get('id'), h['char'], 'L', h['lesson'])
    # falling
    fg = d['stepC_falling']
    def rd(t, l, is_target, tag):
        global total
        total += 1
        ok = t['char'] in lesson_chars(l)
        if is_target and not ok: P('target 不在本课字表', tag, t['char'], 'L', l)
        if (not is_target) and ok and t.get('radical') in ('生字', '他课字') and t['radical'] == '他课字':
            P('distractor 其实属本课', tag, t['char'], 'L', l)
    for t in fg['targets']: rad_src[t['char']][f'falling{u}'] = t['radical']
    for t in fg['distractors']: rad_src[t['char']][f'falling{u}'] = t['radical']
    for g in fg['lessonGroups']:
        for t in g['targets']: rd(t, g['lesson'], True, f'unit{u} falling L{g["lesson"]}')
        for t in g['distractors']: rd(t, g['lesson'], False, f'unit{u} falling L{g["lesson"]}')
    # sentence fill / transfer
    for key in ('stepSentenceFill', 'stepTransfer'):
        st = collections.Counter(); seen = {}
        qs = d[key]['questions']
        for q in qs:
            chk_choice(f'unit{u}.{key}', q['id'], q['options'], q['answerIndex'], st)
            if q['sentence'].count('___') != 1: P('!!', f'unit{u}.{key}', q['id'], '空缺数≠1', q['sentence'])
            ans = q['options'][q['answerIndex']]
            l = q['lesson']
            if l not in LES[u]: P('课次不属本单元', f'unit{u}.{key}', q['id'], l)
            full = q['sentence'].replace('___', ans)
            if len(ans) == 1:
                if ans not in lesson_chars(l):
                    where = [k for k in LES[u] if ans in lesson_chars(k)]
                    P('答案字不属标注课次', f'unit{u}.{key}', q['id'], ans, 'tag L', l, '实属', where or '本单元外')
            else:
                if ans not in lesson_words(l) and ans not in DUDU:
                    where = [k for k in LES[u] if ans in lesson_words(k)]
                    P('答案词不在词语表/读读记记', f'unit{u}.{key}', q['id'], ans, 'tag L', l, '词语表属', where or '无')
                elif ans in lesson_words(l) or ans in DUDU:
                    if ans not in lesson_words(l):
                        pass
                    else:
                        pass
                # 答案词里若含他课识字字
                if ans in lesson_words(l) or ans in DUDU: pass
                wl = [k for k in LES[u] if ans in lesson_words(k)]
                if wl and l not in wl: P('词语属他课', f'unit{u}.{key}', q['id'], ans, 'tag', l, '词表课', wl)
            # 重复
            norm = re.sub(r'选出正确的字：', '', q['sentence'])
            for pid, ps, pa in seen.values():
                r = difflib.SequenceMatcher(None, norm, ps).ratio()
                if norm == ps or r > 0.82:
                    dups.append((f'unit{u}.{key}', q['id'], pid, round(r, 2), norm, ps, ans, pa))
            seen[q['id']] = (q['id'], norm, ans)
        P(f'{key}: {len(qs)} 题, 答案位置分布 {dict(sorted(st.items()))}')
    # reading
    st = collections.Counter()
    for q in d['stepD_reading']['questions']: chk_choice(f'unit{u}.reading', q['id'], q['options'], q['answerIndex'], st)
    P('reading', len(d['stepD_reading']['questions']), '题 位置', dict(st))
    # wordchain
    w = J(f'chinese-unit{u}-wordchain-items.json'); st = collections.Counter()
    for it in w['items']:
        total += 1
        opts = [o['text'] for o in it['options']]; idx = it['answer']['indexes']; ch = it['params']['chain']
        key = ch['startKey']
        if key not in ch['startWord']: P('!!', f'unit{u} wc', it['id'], 'startKey 不在 startWord')
        for i, o in enumerate(opts):
            has = key in o
            if (i in idx) != has: P('!!', f'unit{u} wordchain', it['id'], '选项含接龙字与答案标注不符', o, key, idx)
        if len(idx) != 1: P('wordchain 多选', it['id'])
        for i in idx: st[i] += 1
        if str(key) not in it['stem']['text'] or ch['startWord'] not in it['stem']['text']: P('!!', 'wc stem 不含 key/startWord', it['id'])
        # 选项词是否出自词语表
        if ch['startWord'] not in unit_words[u] and ch['startWord'] not in DUDU: P('接龙起始词不在本单元词语表', f'unit{u}', it['id'], ch['startWord'])
        for o in opts:
            if o not in unit_words[u] and o not in DUDU: P('接龙选项词不在本单元词语表', f'unit{u}', it['id'], o)
        P('wc', it['id'], it['stem']['text'], opts, '答案', [opts[i] for i in idx], 'tagL', it['params']['lesson'])
    P('wordchain', len(w['items']), '题 位置', dict(st))

# ---------- B. learn json ----------
for u in range(1, 5):
    d = J(f'chinese-learn-unit{u}.json'); P(f'\n=== chinese-learn-unit{u}.json')
    for ls in d['lessons']:
        l = ls['lesson']; cc = ls['charCards']
        wr = ls.get('writeChars')
        exp = list(tb.WRI.get(l, ''))
        if l == 8: exp += list(tb.WRI['g3'])
        if l == 12: exp += list(tb.WRI['g4'])
        if wr is None: wr_set = set()
        else: wr_set = set(wr)
        if wr_set != set(exp) and l in (1,2,4,5,6,8,11,12): P('writeChars 与写字表不一致', f'L{l}', '多', sorted(wr_set - set(exp)), '少', sorted(set(exp) - wr_set))
        # cards 覆盖
        need = set(tb.REC.get(l, '')) | set(tb.WRI.get(l, ''))
        miss = need - set(cc)
        if miss: P('字卡缺字(教材识字/写字表有)', f'L{l}', ''.join(sorted(miss)))
        extra = set(cc) - lesson_chars(l) - {c for k in LES[u] for c in lesson_chars(k)}
        if extra: P('字卡含非本单元字', f'L{l}', ''.join(sorted(extra)))
        for ch, v in cc.items():
            total += 1
            pin_src[ch][f'card{u}'] = v['pinyin']; rad_src[ch][f'card{u}'] = v['radical']
            if ch not in v.get('words', [''])[0] and not any(ch in w for w in v.get('words', [])): P('字卡组词不含本字', f'L{l}', ch, v['words'])
        for sc in ls['screens']:
            if sc['type'] == 'check':
                total += 1
                if not (0 <= sc['answerIndex'] < len(sc['options'])): P('!!', 'check 越界', l)
                else: P('check', f'L{l}', sc['text'], sc['options'], '答案', sc['options'][sc['answerIndex']])
            for ch in sc.get('chars', []):
                if ch not in cc: P('screen 字无字卡', f'L{l}', ch)

# ---------- C. 拼音一致 ----------
P('\n=== 同字多来源拼音不一致')
for ch, m in sorted(pin_src.items()):
    vals = set(m.values())
    if len(vals) > 1: P(ch, m)
P('\n=== 同字多来源偏旁不一致（falling 的 radical 字段为「生字/他课字」忽略）')
for ch, m in sorted(rad_src.items()):
    vs = {k: v for k, v in m.items() if v and v not in ('生字', '他课字')}
    if len(set(vs.values())) > 1: P(ch, vs)
if HAVE_PY:
    P('\n=== pypinyin 对照（单字候选读音不含产品读音者）')
    def strip(s): return s
    for ch, m in sorted(pin_src.items()):
        cands = set(x for x in pinyin(ch, style=Style.TONE, heteronym=True)[0])
        for k, v in m.items():
            vv = v.replace('shi', 'shi')
            if v not in cands and v not in ('shi', 'lu', 'bei', 'la', 'ne', 'ni'):
                P('读音不在字典候选', ch, k, v, sorted(cands))

# 已知问题状态
P('\n=== 已知 11 错字 / 7 多音字 状态（U1-4 相关）')
bad = {'解':'孵','呜':'吗','嗝':'嚼','晴':'睛(仅作生字时)','毁':'毅'}
for f in [f'chinese-unit{u}.json' for u in range(1,5)] + [f'chinese-learn-unit{u}.json' for u in range(1,5)]:
    d = J(f)
    s = set()
    def walk(o, path=''):
        if isinstance(o, dict):
            for k, v in o.items():
                if k in ('char',) and isinstance(v, str): s.add(v)
                if path.endswith('charCards'): s.add(k)
                walk(v, path + '/' + k)
        elif isinstance(o, list):
            for x in o: walk(x, path)
    walk(d)
    hit = [c for c in ('解', '呜', '嗝', '毁') if c in s]
    P(f, '错字作为字出现:', hit or '无')
P('多音字当前读音:', {c: {k: v for k, v in pin_src[c].items()} for c in '假骨臂冲系少处中几吗咽碌强禁' if c in pin_src})

P('\n=== 近重复题（>0.82 或相同）')
for x in dups: P(x)
P('\n总核对条目数(含字音/偏旁/选择题/接龙/字卡):', total)
open('/tmp/au_chinese_u1_4/verify_out.txt', 'w').write('\n'.join(out))
print('\n'.join(out))
