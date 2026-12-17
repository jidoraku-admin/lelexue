"""生成逐题知识点映射 assets/tongbian/g3a/chinese-knowledge-points.json（CH-60-c）。

知识点编号：chinese.g3.v1.u<UU>.k<N>
- k1<LL>：第 LL 课识字（字音、偏旁、字形）；match / radical / falling 按题目所属课次归入。
- k150：本单元词语接龙（wordchain，整步一个知识点，键 "*"）。
- k200：本单元词句与阅读运用（sentence / transfer / reading，整步一个知识点，键 "*"）。
用法：python3 -I tool/gen_kp_map.py
"""
import json
import pathlib

root = pathlib.Path(__file__).resolve().parent.parent
data = root / 'assets' / 'data'
out = {'version': 1, 'units': {}}
for u in range(1, 9):
    d = json.loads((data / ('chinese-unit%d.json' % u)).read_text(encoding='utf-8'))
    pre = 'chinese.g%d.v%d.u%02d' % (d['grade'], d['volume'], u)
    lesson = {}
    for p in d['stepA_match']['pairs']:
        lesson[p['id']] = p['lesson']
    cp = d['stepB_cardplay']
    cards = [cp['start']] + cp['hand']
    for c in cards:
        lesson[c['id']] = c['lesson']
    fl = d['stepC_falling']
    fcards = fl['targets'] + fl['distractors']
    for g in fl.get('lessonGroups', []):  # CH-63-b：按课找字组
        fcards += g['targets'] + g['distractors']
    for c in fcards:
        lesson[c['id']] = c['lesson']
    steps = {}
    for step, ids in (
        ('match', [p['id'] for p in d['stepA_match']['pairs']]),
        ('radical', [c['id'] for c in cards]),
        ('falling', [c['id'] for c in fcards]),
    ):
        steps[step] = {i: '%s.k%d' % (pre, 100 + lesson[i]) for i in ids}
    steps['wordchain'] = {'*': pre + '.k150'}
    for step in ('sentence', 'transfer', 'reading'):
        steps[step] = {'*': pre + '.k200'}
    out['units'][str(u)] = steps
(data / 'chinese-knowledge-points.json').write_text(
    json.dumps(out, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
