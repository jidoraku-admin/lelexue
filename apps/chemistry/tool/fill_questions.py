#!/usr/bin/env python3
"""把 tool/fill/*.py 里的补题并入 chemistry_lesson_questions.json（幂等：id 以 lq-*-f 开头的先删再加）。"""
import json, re, glob, importlib.util, os, collections
D = 'assets/rj/g9a/data/'
PFX = 'chemistry.g9.v1.'
cat = json.load(open(D + 'chemistry_catalog.json'))
own = {}
for l in cat['lessons']:
    for p in l.get('points') or []: own.setdefault(p, l['id'])
# 实验活动课原来没有知识点：把它们的细点挂到对应活动课，补题才会出现在这一课的入口里
ACT = {'u02.k036': 'u02.a1', 'u02.k001': 'u02.a1', 'u02.k004': 'u02.a1', 'u04.k030': 'u04.a2', 'u06.k035': 'u06.a3'}
d = json.load(open(D + 'chemistry_lesson_questions.json'))
d['questions'] = [q for q in d['questions'] if not re.match(r'lq-[^-]+-[^-]+-f\d+$', q['id'])]
cnt = collections.Counter()
for f in sorted(glob.glob('tool/fill/u*.py')):
    spec = importlib.util.spec_from_file_location('m', f); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    for kp, lv, prompt, ok, w1, w2, ex in m.Q:
        lesson = ACT.get(kp) or own[kp]
        cnt[lesson] += 1
        qid = 'lq-%s-f%02d' % (lesson.replace('.', '-'), cnt[lesson])
        d['questions'].append({'id': qid, 'lesson': lesson, 'knowledgePointId': PFX + kp, 'level': 1 if kp in ACT else lv, 'prompt': prompt,
                               'options': [ok, w1, w2], 'answerIndex': 0, 'explanation': ex})
json.dump(d, open(D + 'chemistry_lesson_questions.json', 'w'), ensure_ascii=False, indent=2)
open(D + 'chemistry_lesson_questions.json', 'a').write('\n')
# 活动课 points
cs = open(D + 'chemistry_catalog.json', encoding='utf-8').read()
bylesson = collections.defaultdict(list)
for k, l in ACT.items(): bylesson[l].append(k)
for l, ks in bylesson.items():
    i = cs.index('"id": "%s"' % l); j = cs.index('"kind": "activity",', i) + len('"kind": "activity",')
    seg = cs[i:cs.index('}', i)]
    if '"points"' in seg:
        m = re.compile(r'"points": \[[^\]]*\]').search(cs, i); cs = cs[:m.start()] + '"points": ' + json.dumps(sorted(ks)) + cs[m.end():]
    else:
        cs = cs[:j] + ' "points": ' + json.dumps(sorted(ks)) + ',' + cs[j:]
open(D + 'chemistry_catalog.json', 'w', encoding='utf-8').write(cs)
print(dict(cnt), len(d['questions']))
