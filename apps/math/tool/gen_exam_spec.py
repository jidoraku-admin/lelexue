#!/usr/bin/env python3
"""由 docs/data/math-g3a-lesson-kp-map.json 生成数学考试规则 exam-spec（MA-201，决定 0096）。
用法：python3 apps/math/tool/gen_exam_spec.py
换册换版本：改输入 kp 清单与下面的分界单元即可。"""
import json, pathlib
ROOT = pathlib.Path(__file__).resolve().parents[3]
MIDTERM_UNITS = [1, 2, 3, 4]  # 上半册：第 1–4 单元（可改）
m = json.load(open(ROOT / 'docs/data/math-g3a-lesson-kp-map.json', encoding='utf8'))
units = []
for u in m['units']:
    pts, seen = [], set()
    for l in u['lessons']:
        for p in l['points']:
            if p['kp'] in seen:
                continue
            seen.add(p['kp'])
            pts.append({'kpId': p['kp'], 'name': p['name'], 'lessonId': p['learn']['lessonId']})
    units.append({'unitId': 'u%02d' % u['unit'], 'title': u['title'], 'points': pts})
spec = {'editionId': 'pep', 'volume': 'g3a', 'midtermUnitIds': ['u%02d' % i for i in MIDTERM_UNITS], 'units': units}
out = ROOT / 'apps/math/assets/pep/g3a/data/exam/math-g3a-exam-spec.json'
out.write_text(json.dumps(spec, ensure_ascii=False, indent=1) + '\n', encoding='utf8')
print('wrote', out, sum(len(u['points']) for u in units), 'kps')
