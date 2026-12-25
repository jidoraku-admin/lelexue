# -*- coding: utf-8 -*-
"""语文 5-8 单元选词/选字题近似重复检测：同单元内「答案相同且题干字二元组相似度>=0.5」或「补全后的整句相似度>=0.7」。python3 -I 运行。"""
import json, re, itertools
A = '/home/user/lelexue/apps/chinese/assets/tongbian/g3a/'
def bg(s):
    s = re.sub(r'[^\u4e00-\u9fff_]', '', s)
    return {s[i:i + 2] for i in range(len(s) - 1)}
rows = []
for u in range(5, 9):
    d = json.load(open(A + 'chinese-unit%d.json' % u, encoding='utf-8'))
    for blk in ('stepSentenceFill', 'stepTransfer'):
        for q in d[blk]['questions']:
            ans = q['options'][q['answerIndex']]
            s = q['sentence'].replace('选出正确的字：', '')
            rows.append((u, 'u%d.%s' % (u, q['id']), ans, s, s.replace('___', ans)))
n = 0
for (u1, i1, a1, s1, f1), (u2, i2, a2, s2, f2) in itertools.combinations(rows, 2):
    if u1 != u2: continue
    b1, b2 = bg(s1), bg(s2)
    if not b1 or not b2: continue
    jac = len(b1 & b2) / len(b1 | b2)
    bf1, bf2 = bg(f1), bg(f2)
    jf = len(bf1 & bf2) / max(1, len(bf1 | bf2))
    if (a1 == a2 and jac >= 0.45) or jf >= 0.7:
        n += 1
        print('%s | %s | 答案 %s / %s | %.2f %.2f' % (i1, i2, a1, a2, jac, jf)); print('   ', s1); print('   ', s2)
print('近似重复对数', n)
