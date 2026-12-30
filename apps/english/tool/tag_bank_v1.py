#!/usr/bin/env python3
"""给题库每道题补 v1 知识点字段 knowledgePointsV1（EN-T-800/802）。
按题目实际考的内容标：把题干、选项、解析、音频名与 kp-terms 里每个点的词句对照，命中的点都标（一题可多个，最多 3 个，命中词最长的优先）；
一个都没命中时用 kp-bank-map 的初稿（由旧 pep 号对到的点）。旧的 knowledgePoints（pep 号）保留。
用法：python3 tool/tag_bank_v1.py [--check]
"""
import glob, json, re, sys
D = 'assets/data/pep/'
idm = {e['mapId']: e['serviceId'] for e in json.load(open(D + 'kp-idmap.json'))['map']}
T = json.load(open(D + 'kp-terms.json'))['terms']
draft = json.load(open(D + 'kp-bank-map.json'))['map']

def norm(s):
    return ' ' + re.sub(r'\s+', ' ', re.sub(r"[^a-z0-9' ]+", ' ', s.lower())).strip() + ' '

def qtext(q):
    """题干、解析、音频名，加上正确答案的内容；错误选项不算（干扰项不是这题考的点）。"""
    parts = []
    st = q.get('stem', {})
    parts += [st.get('text', ''), str(st.get('audio', ''))]
    a = q.get('answer', {})
    opts = q.get('options', [])
    if isinstance(a, dict) and a.get('kind') == 'choice' and isinstance(a.get('index'), int):
        if 0 <= a['index'] < len(opts):
            o = opts[a['index']]
            parts.append(o.get('text', '') if isinstance(o, dict) else str(o))
    else:
        for o in opts:
            parts.append(o.get('text', '') if isinstance(o, dict) else str(o))
        if isinstance(a, dict):
            for v in a.values():
                if isinstance(v, str): parts.append(v)
                elif isinstance(v, list): parts += [str(i) for i in v]
    parts.append(q.get('explanation', {}).get('text', ''))
    return norm(' '.join(parts))

def tag(q, unit):
    x = qtext(q)
    score = {}
    for mid, code in idm.items():
        if f'.u{unit:02d}.' not in code: continue
        s = 0; multi = False
        for term in T.get(mid, []):
            tn = norm(term).strip()
            if len(tn) < 3: continue
            if f' {tn} ' in x or f' {tn}s ' in x or f' {tn}es ' in x:
                s += len(tn); multi = multi or ' ' in tn
        if s: score[code] = (s, multi)
    # 句型/短语命中时，只靠单个单词命中的点（如 name、nice）不跟着标
    if any(m for _, m in score.values()):
        score = {c: v for c, v in score.items() if v[1]}
    score = {c: v[0] for c, v in score.items()}
    got = sorted(score, key=lambda c: -score[c])[:3]
    if got: return got, 'content'
    out = []
    for k in q.get('knowledgePoints', []):
        mid = draft.get(k)
        if mid and idm.get(mid) and idm[mid] not in out: out.append(idm[mid])
    return out, 'draft'

def main():
    check = '--check' in sys.argv
    total = by = 0; src = {'content': 0, 'draft': 0}; empty = []
    for f in sorted(glob.glob(D + 'question_bank/*.json')):
        d = json.load(open(f))
        unit = int(re.search(r'unit(\d)', f).group(1))
        changed = False
        for q in d.get('questions', []):
            total += 1
            codes, how = tag(q, unit)
            src[how] += 1
            if not codes: empty.append(q['id'])
            if q.get('knowledgePointsV1') != codes:
                q['knowledgePointsV1'] = codes; changed = True
        if changed and not check:
            json.dump(d, open(f, 'w'), ensure_ascii=False, indent=1)
    print(total, src, 'empty', empty[:10])
main()
