# -*- coding: utf-8 -*-
"""第 1–4 单元：找茬题(spot)、教材点题(textbook-point)、课后题(after-class)、园地题(garden)、docs/data 第1单元题库草稿 的全量校验。python3 -I 运行。"""
import json, collections, sys, importlib.util
R = '/home/user/lelexue/'; A = R + 'apps/chinese/assets/tongbian/g3a/'; D = R + 'docs/data/'
J = lambda f, base=A: json.load(open(base + f, encoding='utf8'))
spec = importlib.util.spec_from_file_location('tb', R + 'docs/planning/textbook-alignment/tools/chinese_tb.py')
tb = importlib.util.module_from_spec(spec); spec.loader.exec_module(tb)
try:
    sys.path.insert(0, '/tmp/pyp/lib'); from pypinyin import pinyin, Style; HAVE = True
except Exception: HAVE = False
n = 0
# ---- spot
print('== spot (U1-4)')
cnt = 0
for un in J('chinese-g3a-spot-items.json')['units']:
    if un['unit'] > 4: continue
    ures = set().union(*[set(tb.REC.get(l, '')) | set(tb.WRI.get(l, '')) for l in {1:[1,2,3],2:[4,5,6,7],3:[8,9,10],4:[11,12,13]}[un['unit']]])
    for it in un['items']:
        for e in it['errors']:
            cnt += 1
            t = it['text']; at = e['at']
            # at 可能按 UTF-8 字节或字符；实测
            ch_ok = at < len(t) and t[at] == e['wrong']
            by_ok = len(t.encode('utf8')[:at].decode('utf8', 'ignore')) if False else None
            # 字节偏移
            b = t.encode('utf8'); by_ok = at < len(b) and b[at:at+3].decode('utf8', 'ignore') == e['wrong']
            if not (ch_ok or by_ok): print('!! at 指向错误', it['id'], at, e['wrong'], t)
            if e['right'] not in e['options']: print('!! 正确字不在选项', it['id'])
            if e['wrong'] in e['options'] and False: pass
            if e['wrong'] == e['right']: print('!! wrong==right', it['id'])
            print(f"{it['id']} at={at} {'字符' if ch_ok else ('字节' if by_ok else '?')} {e['wrong']}→{e['right']} 选项{e['options']} 正确字属本单元字表:{e['right'] in ures} 错字属本单元:{e['wrong'] in ures}")
            fixed = t.replace(e['wrong'], e['right'], 1)
print('找茬错点数', cnt)
# ---- generic Q&A
def gen(tag, items):
    global n
    st = collections.Counter()
    for it in items:
        n += 1
        if 'pairs' in it:
            continue
        o = it['options']; a = it['answer']
        if a not in o: print('!! 答案不在选项', tag, it['id'])
        if len(set(o)) != len(o): print('!! 选项重复', tag, it['id'])
        st[o.index(a)] += 1
    print(tag, '题数', len(items), '答案位置', dict(sorted(st.items())))
print('\n== textbook-point')
pairs = []
allq = []
for g in J('chinese-g3a-textbook-point-items.json')['groups']:
    if g['unit'] > 4: continue
    allq += g['items']
    for it in g['items']:
        if 'pairs' in it: pairs += it['pairs']
gen('tbpoint', allq)
print('连线对数', len(pairs))
# pairs 拼音对照 charCards / pypinyin
card = {}
for u in range(1, 5):
    for ls in J(f'chinese-learn-unit{u}.json')['lessons']:
        for ch, v in ls['charCards'].items(): card.setdefault(ch, v['pinyin'])
for c, p in pairs:
    if len(c) == 1 and c in card and card[c] != p: print('连线读音与字卡不一致', c, p, card[c])
    if len(c) == 1 and HAVE and p not in pinyin(c, style=Style.TONE, heteronym=True)[0] and p not in ('shi',): print('连线读音不在字典候选', c, p)
print('\n== after-class')
items = []
for ls in J('chinese-g3a-after-class-items.json')['lessons']:
    if ls['unit'] <= 4: items += ls['items']
gen('after', items)
print('\n== garden U1-4')
items = []
for u in range(1, 5):
    for g in J(f'chinese-garden-unit{u}.json')['groups']: items += g['items']
gen('garden', items)
# ---- docs/data 第1单元草稿 vs app
print('\n== docs/data 第1单元 question-model 草稿 vs 产品 chinese-unit1.json')
u1 = J('chinese-unit1.json')
sf = {q['sentence']: (q['options'], q['options'][q['answerIndex']]) for q in u1['stepSentenceFill']['questions']}
dd = J('chinese-g3a-unit1-sentence-fill-items.json', D)['items']
mis = 0
for it in dd:
    s = it['stem']['text']; o = [x['text'] for x in it['options']]; a = o[it['answer']['index']]
    if s not in sf: print('草稿句子在产品中不存在', it['id'], s); mis += 1
    elif sf[s][1] != a or set(sf[s][0]) != set(o): print('草稿与产品选项/答案不同', it['id'], s); mis += 1
print('sentence-fill 草稿', len(dd), '题，与产品不一致', mis, '；产品题数', len(sf))
tr = {q['sentence']: q['options'][q['answerIndex']] for q in u1['stepTransfer']['questions']}
rd = {q['question']: q['options'][q['answerIndex']] for q in u1['stepD_reading']['questions']}
dd = J('chinese-g3a-unit1-transfer-reading-items.json', D)['items']; mis = 0
for it in dd:
    s = it['stem']['text']; o = [x['text'] for x in it['options']]; a = o[it['answer']['index']]
    ref = tr.get(s) or rd.get(s)
    if ref is None: print('草稿题在产品中不存在', it['id'], s); mis += 1
    elif ref != a: print('草稿答案与产品不同', it['id'], s); mis += 1
print('transfer-reading 草稿', len(dd), '题 不一致', mis, '；产品 transfer', len(tr), 'reading', len(rd))
for f, key in (('chinese-g3a-unit1-radical-items.json', 'radical'), ('chinese-g3a-unit1-timed-items.json', 'timed')):
    dd = J(f, D)['items']
    for it in dd:
        o = [x['text'] for x in it['options']]; a = o[it['answer']['index']]
        rad = it['params'].get('radical') or it['stem']['text'].split('「')[1][0]
        # 用字卡偏旁核对
        cr = None
        for ls in J('chinese-learn-unit1.json')['lessons'] + J('chinese-learn-unit3.json')['lessons']:
            if a in ls['charCards']: cr = ls['charCards'][a]['radical']
        others = []
        for x in o:
            if x == a: continue
            for ls in J('chinese-learn-unit1.json')['lessons'] + J('chinese-learn-unit3.json')['lessons']:
                if x in ls['charCards']: others.append((x, ls['charCards'][x]['radical']))
        flag = '' if cr == rad and all(r != rad for _, r in others) else '  <<<<'
        print(key, it['id'], it['stem']['text'], o, '答案', a, '字卡偏旁', cr, '干扰项偏旁', others, flag)
m = J('chinese-g3a-unit1-match-items.json', D)['items']
cp = {}
for ls in J('chinese-learn-unit1.json')['lessons']:
    for ch, v in ls['charCards'].items(): cp[ch] = v['pinyin']
for it in m:
    for c, p in it['answer']['pairs']:
        if cp.get(c) != p: print('match 草稿读音与字卡不同', it['id'], c, p, cp.get(c))
print('match 草稿', len(m), '题 共', sum(len(i['answer']['pairs']) for i in m), '对')
