# 英语 U1-3 游戏数据 + 学页小检查 + 附录/阅读/字母 题 脚本核对：python3 -I english_u1-3_games.py
import json, re, os, collections
ROOT = '/home/user/lelexue/apps/english/assets'
PEP = ROOT + '/data/pep'
vocab = json.load(open('/home/user/lelexue/docs/data/english-pep-g3a-vocab.json'))['units']
zhmap = {}
for u, ws in vocab.items():
    for w in ws: zhmap.setdefault(w['en'].lower(), []).append((u, w['zh']))
sent = json.load(open('/home/user/lelexue/docs/data/english-pep-g3a-sentences.json'))
def unit_of(word):
    return [u for u, z in zhmap.get(word.lower(), [])]
def words(s): return [w.lower().strip("'") for w in re.findall(r"[A-Za-z']+", s)]
cum = {n: set() for n in (1, 2, 3)}
for n in (1, 2, 3):
    for k in range(1, n + 1):
        for w in vocab[f'Unit {k}']:
            for t in words(w['en']): cum[n].add(t)
FUNC = set("a an the is are am i you your my it it's its what's this that to too we our here there me oh ok hello hi bye do don't have can with for of and not no yes like come in let's go look i'm how".split())
def oov(n, s):
    out = []
    for t in words(re.sub(r'[\u4e00-\u9fff]+', ' ', s)):
        if t in FUNC or t in cum[n] or t.rstrip('s') in cum[n]: continue
        out.append(t)
    return out
# ---- match_clear
d = json.load(open(PEP + '/match_clear.json'))['units']
print('== match_clear')
for u in (1, 2, 3):
    g = d[f'unit{u}']; rows, cols = g['grid']; ps = g['pairs']
    print(f'unit{u} grid {rows}x{cols} 格数={rows*cols} 配对数={len(ps)} 需要={rows*cols//2}')
    zhs = [p['zh'] for p in ps]
    if len(set(zhs)) != len(zhs): print('  zh 重复', zhs)
    for p in ps:
        for k in ('img',):
            if not os.path.exists(f"{ROOT}/art/pep/words/{p[k]}.svg"): print('  缺图', p[k])
        if not os.path.exists(f"{ROOT}/audio/{p['audio']}.wav"): print('  缺音频', p['audio'])
        vz = [z for uu, z in zhmap.get(p['en'], [])]
        if p['zh'] not in vz: print(f"  zh 与词表不同: {p['en']} 游戏={p['zh']} 词表={vz}")
        if p['en'] not in cum[u]: print('  词不在 U1-%d 词表: %s' % (u, p['en']))
# ---- sentence_tap / read_along
for fn in ('sentence_tap', 'read_along_score'):
    d = json.load(open(f'{PEP}/{fn}.json'))['units']
    print('==', fn)
    for u in (1, 2, 3):
        its = d.get(f'unit{u}', {}).get('items', [])
        print(f'unit{u} 题数={len(its)}')
        for it in its:
            o = oov(u, it['en'])
            if o: print('  非本单元词', it['id'], it['en'], o)
        ens = [i['en'] for i in its]
        if len(set(ens)) != len(ens): print('  重复')
# ---- ruin_puzzle
d = json.load(open(PEP + '/ruin_puzzle.json'))['units']
print('== ruin_puzzle')
for u in (1, 2, 3):
    for p in d[f'unit{u}']['passages']:
        print(p['id'], ' | '.join(p['chunks']), '=>', p['zh'])
        zs = [x for x in re.split(r'(?<=[。？！])', p['zh']) if x]
        if len(zs) != len(p['chunks']): print('   !! 中文句数', len(zs), '与碎片数', len(p['chunks']), '不一致')
        if len(set(zs)) != len(zs): print('   !! 中文有重复句', zs)
        for c in p['chunks']:
            o = oov(u, c)
            if o: print('   非本单元词', c, o)
# ---- guess_sort
d = json.load(open(PEP + '/guess_sort.json'))['units']
print('== guess_sort')
for u in (1, 2, 3):
    for s in d[f'unit{u}']['sets']:
        gs = {g['id'] for g in s['groups']}
        for it in s['items']:
            if it['group'] not in gs: print('  组不存在', it)
            vz = [z for uu, z in zhmap.get(it['word'], [])]
            if it['zh'] not in vz: print(f"  zh 与词表不同: {it['word']} 游戏={it['zh']} 词表={vz}")
        print(s['id'], len(s['items']), collections.Counter(i['group'] for i in s['items']))
# ---- dialogue_play
d = json.load(open(PEP + '/dialogue_play.json'))['units']
print('== dialogue_play')
for u in (1, 2, 3):
    for sc in d[f'unit{u}']['scenes']:
        for i, st in enumerate(sc['steps']):
            c = sum(1 for x in st['choices'] if x['correct'])
            print(f"u{u} {sc['title']} step{i+1} 「{st['line']}」 正确数={c} 选项={[x['text'] for x in st['choices']]}")
            for x in st['choices']:
                o = oov(u, x['text'] + ' ' + st['line'])
                if o: print('   非本单元词', o)
# ---- listen_place
d = json.load(open(PEP + '/listen_place.json'))['units']
print('== listen_place', list(d.keys()))
for t in d['unit1']['tasks']:
    print(t['prompt'], '->', t['slot'], t['item'] == t['slot'])
ex = json.load(open(PEP + '/exam_hall.json'))['units']
print('== exam_hall: U2/U3 含 listen_place 任务而 listen_place 无 U2/U3 数据:', [u for u in ('unit2', 'unit3') if any(t['kind'] == 'listen_place' for t in ex[u]['tasks']) and u not in d])
lp = json.load(open(ROOT + '/data/lesson_play.json'))['lessons']
print('lesson_play 第2课含 listen_place/shop_stall（U2/U3 无数据）:', lp['2'])
# ---- 学页小检查
print('== learn checks')
for u in (1, 2, 3):
    L = json.load(open(f'{ROOT}/learn/pep/unit{u}.json'))
    for l in L['lessons']:
        for s in l['screens']:
            c = s.get('check')
            if c:
                ok = 0 <= c['answer'] < len(c['options'])
                print(u, l['lessonId'], c['prompt'], c['options'], '答案=', c['options'][c['answer']] if ok else '越界', 'replay', c.get('replayScreen'), '<', len(l['screens']))
                if c.get('replayScreen', 0) >= len(l['screens']): print('   !! replayScreen 越界')
# ---- 阅读/字母/附录
print('== reading_time / letters / appendix (U1-3)')
R = json.load(open(ROOT + '/learn/pep/reading_time.json'))['passages'][:3]
for p in R:
    for q in p['questions']: print(p['passageId'], q['q'], q['options'], q['answer'])
A = json.load(open(ROOT + '/learn/pep/appendix.json'))
for k in ('appendix1', 'appendix2', 'appendix5'):
    for it in A[k]:
        if it.get('unit') in ('Unit 1', 'Unit 2', 'Unit 3'):
            for p in it['practice']:
                ok = 0 <= p['answer'] < len(p['options'])
                print(k, it.get('unit'), p['stem'], p['options'], '答案=', p['options'][p['answer']] if ok else '越界')
Lt = json.load(open(ROOT + '/learn/pep/letters.json'))['pages'][:3]
for p in Lt:
    for q in p['listenFirstSound']:
        print(p['pageId'], q['word'], q['options'], '答案=', q['options'][q['answer']], '首字母相符' if q['word'][0] == q['options'][q['answer']] else '!! 首字母不符')
