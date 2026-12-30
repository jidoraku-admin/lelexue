"""给 letters.json 每页补练习（EN-T-830/832）：
sounds（B 类，看词选首字母/选词）与 read（A 类，拼读、首中尾字母、选词），写入 `practice`；
并写 `kp`（v1 知识点号，取自 kp-idmap 的 letters-sounds / letters-read）。
听音题里不用 10 个存疑词（bag、cab、dig、lab、led、am、gab、o'clock、win、yo-yo）。
重跑结果不变。"""
import json, os
A = os.path.join(os.path.dirname(__file__), '..', 'assets')
P = os.path.join(A, 'learn/pep/letters.json')
IDM = json.load(open(os.path.join(A, 'data/pep/kp-idmap.json')))['map']
SUSPECT = {'bag', 'cab', 'dig', 'lab', 'led', 'am', 'gab', "o'clock", 'win', 'yo-yo'}
d = json.load(open(P))


def code(u, kind):
    mid = 'en.g3a.u%02d.a.letters-%s' % (u, kind)
    return [x['serviceId'] for x in IDM if x['mapId'] == mid][0]


def pick(opts_pool, ans, n=3, salt=0):
    pool = [o for o in opts_pool if o.lower() != ans.lower()]
    out = pool[salt % max(1, len(pool)):] + pool[:salt % max(1, len(pool))]
    opts = out[:n - 1]
    pos = salt % n
    opts.insert(pos, ans)
    return opts, pos


for u, pg in enumerate(d['pages'], 1):
    # 听首音题里换掉存疑词
    for q in pg['listenFirstSound']:
        if q['word'].lower() in SUSPECT:
            lt = q['options'][q['answer']]
            for l in pg['letters']:
                if l['lower'] == lt:
                    q['word'] = [w for w in l['words'] if w.lower() not in SUSPECT][0]
    lets = [l['lower'] for l in pg['letters']]
    prac = []
    # sounds：看词选首字母（每个字母一题，不含存疑词）
    for i, l in enumerate(pg['letters']):
        w = [x for x in l['words'] if x.lower() not in SUSPECT][-1]
        opts, a = pick(lets + [c for c in 'mst' if c not in lets], l['lower'], 3, i)
        prac.append({'kind': 'sounds', 'prompt': '看一看，「%s」以哪个字母开头？' % w,
                     'options': opts, 'answer': a})
    # read：5 题
    W = pg['readWords']
    n = len(W)

    def spell(w):
        return ' - '.join(w.lower())
    letters_pool = sorted({c for w in W for c in w.lower()})
    forms = [
        ('read', lambda w: '把 %s 拼起来，是哪个词？' % spell(w), 'word', W[0]),
        ('read', lambda w: '「%s」的第一个字母是？' % w, 'first', W[1 % n]),
        ('read', lambda w: '「%s」中间的字母是？' % w, 'mid', W[2 % n]),
        ('read', lambda w: '「%s」最后一个字母是？' % w, 'last', W[0]),
        ('read', lambda w: '把 %s 拼起来，是哪个词？' % spell(w), 'word', W[-1]),
    ]
    for j, (k, f, how, w) in enumerate(forms):
        lw = w.lower()
        if how == 'word':
            opts, a = pick(W, w, 3, j)
            ans = w
        else:
            ans = {'first': lw[0], 'mid': lw[len(lw) // 2], 'last': lw[-1]}[how]
            pool = [c for c in letters_pool if c != ans]
            pool = pool + [c for c in 'tpsm' if c not in pool and c != ans]
            opts, a = pick(pool, ans, 3, j)
        prac.append({'kind': k, 'prompt': f(w), 'options': opts, 'answer': a,
                     'backup': j >= 3})
    keep = [q for q in pg.get('practice', []) if q['kind'] == 'names']  # 字母大小写题（手写生成，保留）
    names_kp = (pg.get('kp') or {}).get('names')
    pg['practice'] = prac + keep
    pg['kp'] = {'sounds': code(u, 'sounds'), 'read': code(u, 'read')}
    if names_kp:
        pg['kp']['names'] = names_kp

json.dump(d, open(P, 'w'), ensure_ascii=False, indent=1)
open(P, 'a').write('\n')
