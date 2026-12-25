# 英语 U1-3 题库全量脚本核对：python3 -I english_u1-3_bank.py
import json, re, glob, os, collections
ROOT = '/home/user/lelexue'
PEP = ROOT + '/apps/english/assets/data/pep'
M = 0xffffffff
def mul32(a, b): return (a * b) & M
def fnv(s):
    h = 0x811c9dc5
    for c in s.encode('utf-16-le')[::2] if False else [ord(x) for x in s]:
        h ^= c; h = mul32(h, 0x01000193)
    return h
def shuffle(qid, n, ans, salt=0):
    shuffled = list(range(n))
    state = (fnv(qid) ^ mul32(salt & M, 0x9e3779b1)) & M
    def nxt():
        nonlocal state
        state = (state + 0x9e3779b9) & M
        z = state
        z = mul32(z ^ (z >> 16), 0x85ebca6b)
        z = mul32(z ^ (z >> 13), 0xc2b2ae35)
        return (z ^ (z >> 16)) & M
    for i in range(n - 1, 0, -1):
        j = nxt() % (i + 1)
        shuffled[i], shuffled[j] = shuffled[j], shuffled[i]
    return shuffled.index(ans)
vocab = json.load(open(ROOT + '/docs/data/english-pep-g3a-vocab.json'))['units']
unit_words = {}
for u, ws in vocab.items():
    n = int(u.split()[1]); unit_words[n] = set()
    for w in ws:
        for t in re.findall(r"[A-Za-z']+", w['en']): unit_words[n].add(t.lower())
FUNC = set("a an the is are am i you your my it it's its what's this that to too we our he she they his her in on at of and or not no yes do don't does have has can with for from here there me please oh ok hello hi bye good nice meet thank thanks sorry like be let's go come look wave point into mike sarah chen jie wu binbin sam miss white zoom zip as if so but who how what where when why which yes it's i'm you're isn't is".split())
FUNC |= set("morning ".split())
bad = collections.defaultdict(list)
rows = []; pos_all = collections.Counter(); pos_raw = collections.Counter(); report = []
stems = collections.defaultdict(list)
for u in (1, 2, 3):
    for t in ['choose', 'complete_dialogue', 'judge_passage', 'listen_choose', 'transform']:
        f = f'{PEP}/question_bank/unit{u}_{t}.json'
        d = json.load(open(f)); salt = d.get('shuffleSalt', 0)
        pos = collections.Counter(); n = 0
        ids = set()
        for q in d['questions']:
            n += 1; qid = q['id']
            if qid in ids: report.append(f'DUP-ID {qid}')
            ids.add(qid)
            a = q['answer']; txt = q['stem']['text']
            key = (t, re.sub(r'\s+', ' ', txt).strip(), q['stem'].get('audio', ''))
            stems[key].append(qid)
            if t == 'transform':
                if not a.get('accepted'): report.append(f'{qid} 无 accepted')
                continue
            opts = [o['text'] for o in q['options']]
            if not (0 <= a['index'] < len(opts)): report.append(f'{qid} 答案下标越界')
            if len(set(o.lower() for o in opts)) != len(opts): report.append(f'{qid} 选项重复 {opts}')
            raw = a['index']; pos_raw[raw] += 1
            new = shuffle(qid, len(opts), raw, salt)
            pos[new] += 1; pos_all[(len(opts), new)] += 1
            right = opts[raw]; ex = q['explanation']['text']
            # 解析里出现了干扰项原文而没出现正确项
            for i, o in enumerate(opts):
                if i != raw and len(o) > 3 and o in ex and right not in ex:
                    report.append(f'{qid} 解析含干扰项「{o}」不含正确项「{right}」')
        # a/an
        for q in d['questions']:
            blob = q['stem']['text'] + ' ' + ' '.join(o['text'] for o in q.get('options', []))
            for m in re.finditer(r"\b([Aa]n?) ([A-Za-z]+)", blob):
                art, w = m.group(1).lower(), m.group(2).lower()
                v = w[0] in 'aeiou' and w not in ('uniform',)
                if (art == 'a' and v) or (art == 'an' and not v): report.append(f"{q['id']} a/an 可疑: {m.group(0)}")
            # 超单元词
            texts = [q['stem']['text'], q['stem'].get('audio', '')] + [o['text'] for o in q.get('options', [])]
            if t == 'transform': texts += q['answer']['accepted']
            for x in texts:
                x = re.sub(r'[\u4e00-\u9fff]+', ' ', x)
                for w in re.findall(r"[A-Za-z']+", x):
                    wl = w.lower().strip("'")
                    if wl in FUNC: continue
                    known = set().union(*[unit_words[k] for k in range(1, u + 1)])
                    if wl in known or wl + 's' in known or wl.rstrip('s') in known: continue
                    other = [k for k in range(1, 7) if wl in unit_words[k] or wl.rstrip('s') in unit_words[k]]
                    bad[q['id']].append(f'{w}(U{other[0] if other else "?"})')
        rows.append((os.path.basename(f), n, dict(pos)))
tot = sum(r[1] for r in rows)
print('文件 / 题数 / 洗牌后答案位置分布')
for r in rows: print(r)
print('总题数', tot)
print('洗牌前答案位置(选择类)', dict(pos_raw))
print('洗牌后(选项数,位置)', dict(sorted(pos_all.items())))
print('--- 结构/解析/重复/冠词 问题 ---'); print('\n'.join(report) or '无')
print('--- 重复题干 ---')
for k, v in stems.items():
    if len(v) > 1: print(v, k[1][:60])
print('--- 题干/选项里出现的非本册至本单元词(U? 表示出现在哪一单元词表或不在词表) ---')
for k, v in bad.items(): print(k, sorted(set(v)))
