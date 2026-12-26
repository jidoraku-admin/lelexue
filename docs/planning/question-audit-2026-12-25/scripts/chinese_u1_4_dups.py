# -*- coding: utf-8 -*-
"""第 1–4 单元选词/迁移题的重复与近重复（同答案且句子相似>0.7，或句子完全相同）。python3 -I 运行。"""
import json, re, difflib, itertools
A = '/home/user/lelexue/apps/chinese/assets/tongbian/g3a/'
for u in range(1, 5):
    d = json.load(open(A + f'chinese-unit{u}.json', encoding='utf8'))
    qs = []
    for k in ('stepSentenceFill', 'stepTransfer'):
        for q in d[k]['questions']:
            qs.append((k[4:7] + ':' + q['id'], re.sub('选出正确的字：', '', q['sentence']), q['options'][q['answerIndex']]))
    print(f'== unit{u} 共 {len(qs)} 题')
    for (a, sa, aa), (b, sb, ab) in itertools.combinations(qs, 2):
        if aa == ab:
            r = difflib.SequenceMatcher(None, sa, sb).ratio()
            if r >= 0.7: print(f'{a} ≈ {b}  r={r:.2f}  答案={aa}\n   {sa}\n   {sb}')
        elif sa == sb: print('同句不同答案', a, b)
