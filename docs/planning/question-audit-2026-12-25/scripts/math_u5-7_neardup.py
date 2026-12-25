# 近重复题：题干相似度 >= 0.9 且正确答案文本相同
import json, glob, os, difflib, re
D = '/home/user/lelexue/apps/math/assets/pep/g3a/data/'
Q = []
for f in sorted(glob.glob(D + 'math-g3-unit0[567]-*items.json')):
    for it in json.load(open(f))['items']:
        if 'stem' in it:
            Q.append((it['id'][-8:], re.sub(r'\s+', '', it['stem']['text']), it['options'][it['answer']['index']]['text'].replace(' ', ''), sorted(o['text'].replace(' ', '') for o in it['options'])))
for i in range(len(Q)):
    for j in range(i + 1, len(Q)):
        r = difflib.SequenceMatcher(None, Q[i][1], Q[j][1]).ratio()
        if r >= 0.88 and Q[i][2] == Q[j][2]:
            print('%s | %s | %.2f | %s | 选项相同=%s' % (Q[i][0], Q[j][0], r, Q[i][1][:30], Q[i][3] == Q[j][3]))
