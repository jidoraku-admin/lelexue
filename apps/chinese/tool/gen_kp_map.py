"""生成逐题知识点映射 <册目录>/chinese-knowledge-points.json（CH-60-c；CH-69-e 参数化）。

知识点编号：chinese.g<年级>.v<册>.u<UU>.k<N>（年级、册取自各单元 json 的 grade、volume）
- k1<LL>：第 LL 课识字（字音、偏旁、字形）；match / radical / falling 按题目所属课次归入。
- k150：本单元词语接龙（wordchain，整步一个知识点，键 "*"）。
- k200：本单元词句与阅读运用（sentence / transfer / reading，整步一个知识点，键 "*"）。
单元清单取自册目录里的 chinese-unit<N>.json，不写死单元数与版本、册。
用法：python3 -I tool/gen_kp_map.py [--data-dir assets/tongbian/g3a]（相对 apps/chinese）
"""
import argparse
import json
import pathlib
import re

root = pathlib.Path(__file__).resolve().parent.parent
ap = argparse.ArgumentParser()
ap.add_argument('--data-dir', default='assets/tongbian/g3a', help='册数据目录，相对 apps/chinese')
data = (root / ap.parse_args().data_dir).resolve()
units = []
for p in data.glob('chinese-unit*.json'):
    m = re.fullmatch(r'chinese-unit(\d+)\.json', p.name)
    if m:
        units.append(int(m.group(1)))
units.sort()
if not units:
    raise SystemExit('册目录里没有 chinese-unit<N>.json：%s' % data)
out = {'version': 1, 'units': {}}
for u in units:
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
