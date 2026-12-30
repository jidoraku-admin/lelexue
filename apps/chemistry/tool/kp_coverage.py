#!/usr/bin/env python3
"""C-IN-316/317：每个知识点（203 个）在各星级有多少次可计分的作答，输出表格到 docs/planning/mastery-audit。

口径与 lib/content/play_coverage.dart 一致：倒水分类每个物品、碎片拼词每个目标词、三合一每组各算一次；
选择题每题一次；其他操作式（搭建/实验/配对等）只数「对象个数」，不折算作答次数。
用法：python3 tool/kp_coverage.py            写 chemistry-kp-coverage.md
"""
import json, glob, os, collections, re
D = 'assets/rj/g9a/data/'
PFX = 'chemistry.g9.v1.'
idmap = {e['serviceId']: e for e in json.load(open('../../docs/data/chemistry-g9a-kp-idmap.json'))['map']}
cat = json.load(open(D + 'chemistry_catalog.json'))
title = {PFX + k['id']: k['title'] for k in cat['knowledgePoints']}
lesson_of = {}
for l in cat['lessons']:
    if l['kind'] == 'lesson' or True:
        for p in l.get('points') or []:
            lesson_of.setdefault(PFX + p, l['id'])
quiz = collections.Counter(); play = collections.Counter(); other = collections.Counter()

def level(o): return int(o.get('level') or 1)

def walk(o, fn):
    if isinstance(o, dict):
        fn(o)
        for v in o.values(): walk(v, fn)
    elif isinstance(o, list):
        for v in o: walk(v, fn)

for f in sorted(glob.glob(D + '*.json')):
    n = os.path.basename(f)
    if n in ('chemistry_catalog.json', 'kp-idmap.json', 'kp-legacy-split.json'): continue
    d = json.load(open(f))
    def fn(o, n=n):
        k = o.get('knowledgePointId')
        if not k: return
        lv = level(o)
        if 'prompt' in o and 'options' in o: quiz[(k, lv)] += 1
        elif n.startswith('chemistry_pour_sort') and 'items' in o: play[(k, lv)] += len(o['items'])
        elif n == 'chemistry_fragment_words.json' and 'targets' in o: play[(k, lv)] += len(o['targets'])
        elif n == 'chemistry_triple_match.json' and 'groups' in o: play[(k, lv)] += len(o['groups'])
        elif 'prompt' in o or 'id' in o: other[(k, lv)] += 1
    walk(d, fn)

rows = []; short = []
for sid, e in sorted(idmap.items()):
    t = [quiz[(sid, l)] + play[(sid, l)] for l in (1, 2, 3)]
    o = [other[(sid, l)] for l in (1, 2, 3)]
    rows.append((sid, e['class'], title.get(sid, ''), lesson_of.get(sid, ''), [quiz[(sid, l)] for l in (1, 2, 3)], [play[(sid, l)] for l in (1, 2, 3)], o))
    if e['class'] != 'C':
        for l in (1, 2, 3):
            if t[l - 1] < 5: short.append((sid, e['class'], title.get(sid, ''), l, t[l - 1], o[l - 1]))
out = ['# 化学知识点题量表（C-IN-316）', '',
       '口径：每个知识点（203 个，编码见 `docs/data/chemistry-g9a-kp-idmap.json`）在 1★/2★/3★ 各有多少次可计分作答；掌握门槛是每星至少 5 次作答。',
       '「题」= 选择题数；「玩」= 倒水分类物品数＋碎片拼词目标词数＋三合一组数（与入口隐藏三选一的口径一致）；「操」= 其他操作式对象个数（搭建、实验、配对等，不折算次数）。',
       '类别 A/B 为核心点，C 为了解类（不强求）。由 `apps/chemistry/tool/kp_coverage.py` 生成，数据变了重跑。', '']
out += ['## 一、缺题清单（核心点 A/B 类、某星级「题＋玩」不足 5 次）', '',
        f'共 {len(short)} 处（{len({s[0] for s in short})} 个知识点）。「操」列大于 0 的，已有操作式对象但没按次数计分，补题时先看能否改成计分。', '',
        '| 知识点 | 类 | 名称 | 星级 | 题＋玩 | 操 |', '|---|---|---|---|---|---|']
for sid, c, t, l, n, o in short: out.append(f'| {sid[len(PFX):]} | {c} | {t[:28]} | {l}★ | {n} | {o} |')
out += ['', '## 二、全部知识点', '', '| 知识点 | 类 | 所在课 | 名称 | 题 1/2/3★ | 玩 1/2/3★ | 操 1/2/3★ |', '|---|---|---|---|---|---|---|']
for sid, c, t, ls, q, p, o in rows:
    out.append(f'| {sid[len(PFX):]} | {c} | {ls} | {t[:28]} | {"/".join(map(str,q))} | {"/".join(map(str,p))} | {"/".join(map(str,o))} |')
os.makedirs('../../docs/planning/mastery-audit', exist_ok=True)
open('../../docs/planning/mastery-audit/chemistry-kp-coverage.md', 'w').write('\n'.join(out) + '\n')
print('kp', len(rows), '缺题处', len(short), '涉及点', len({s[0] for s in short}), 'C类', sum(1 for r in rows if r[1] == 'C'))
tot = collections.Counter()
for sid, c, *_ in rows:
    for l in (1, 2, 3):
        if quiz[(sid, l)] + play[(sid, l)] == 0: tot[l] += 1
print('完全没有题的点数（按星级）', dict(tot))
