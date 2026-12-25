# -*- coding: utf-8 -*-
"""语文 5-8 单元：答案线索统计（正确项是否总是最长项）与运行时答案位置。python3 -I 运行。"""
import json, collections
A = '/home/user/lelexue/apps/chinese/assets/tongbian/g3a/'
def longest(opts, ans):
    m = max(len(o) for o in opts)
    return len(ans) == m and sum(1 for o in opts if len(o) == m) == 1
res = collections.OrderedDict()
def add(k, opts, ans):
    r = res.setdefault(k, [0, 0]); r[1] += 1; r[0] += longest(opts, ans)
ac = json.load(open(A + 'chinese-g3a-after-class-items.json', encoding='utf-8'))
for L in ac['lessons']:
    if L['lesson'] >= 14:
        for it in L['items']: add('after-class(14-26)', it['options'], it['answer'])
for u in range(5, 9):
    for g in json.load(open(A + 'chinese-garden-unit%d.json' % u, encoding='utf-8'))['groups']:
        for it in g['items']: add('garden-unit5-8', it['options'], it['answer'])
    d = json.load(open(A + 'chinese-unit%d.json' % u, encoding='utf-8'))
    for q in d['stepD_reading']['questions']: add('reading u5-8', q['options'], q['options'][q['answerIndex']])
tp = json.load(open(A + 'chinese-g3a-textbook-point-items.json', encoding='utf-8'))
for g in tp['groups']:
    if g['unit'] >= 5 and g['id'].startswith(('synonym', 'polyphone')):
        for it in g['items']: add('textbook-point choice(sy/pb)', it['options'], it['answer'])
for k, (a, n) in res.items(): print('%-30s 正确项为唯一最长项 %d/%d (%.0f%%)' % (k, a, n, 100 * a / n))
