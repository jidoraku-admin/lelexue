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

# ---- 分层与分组（2026-12-30 协调者口径）：要会用/会算/会做 = 核心；史实、人名、数据、阅读栏目、知道就行 = 了解 ----
KNOW = {
 'u01': [1,2,3,4,32], 'u02': [5,6,10,13,14,17,18,21,22,23,24,25,34,37,38],
 'u03': [7,8,9,17,18,23,24,28], 'u04': [1,9,10,11,18,21,29,31],
 'u05': [1,13,15], 'u06': [6,11,12,13,24,26,27,36], 'u07': [6,7,15,16,18,19,21,22,23,24]}
know = {f'{PFX}{u}.k{n:03d}' for u, ns in KNOW.items() for n in ns}
def tier(sid): return 'C' if sid in know or idmap[sid]['class'] == 'C' else 'A'
# 分组：同一课里按课本顺序（KP 序号）相邻的核心点，每组最多 3 个、掌握判定合计 5 次；实验活动/跨学科里的点各自成组
kpnum = lambda sid: idmap[sid]['mapId']
bylesson = collections.defaultdict(list)
for sid in sorted(idmap, key=kpnum):
    if tier(sid) == 'A': bylesson[lesson_of.get(sid, sid.split('.')[-2] + '.x')].append(sid)
groups = {}; gof = {}
for ls, ids in sorted(bylesson.items()):
    for i in range(0, len(ids), 3):
        g = f'G-{ls}-{i//3+1}'; groups[g] = ids[i:i+3]
        for x in groups[g]: gof[x] = g
json.dump({'note': '核心/了解分层与掌握分组（编码不动）；由 tool/kp_coverage.py 生成，改规则改脚本', 'know': sorted(know), 'groups': groups},
          open('../../docs/data/chemistry-g9a-kp-tiers.json', 'w'), ensure_ascii=False, indent=1)
gt = collections.defaultdict(lambda: [0, 0, 0])
for g, ids in groups.items():
    for x in ids:
        for l in (1, 2, 3): gt[g][l-1] += quiz[(x, l)] + play[(x, l)]
gshort = [(g, l+1, gt[g][l]) for g in sorted(groups) for l in range(3) if gt[g][l] < 5]
print('核心点', sum(len(v) for v in groups.values()), '了解点', len(know | {s for s in idmap if idmap[s]['class']=='C'}), '分组', len(groups), '缺口(组×星)', len(gshort), '涉及组', len({g for g,_,_ in gshort}))
print('按星级缺口', {l: sum(1 for g,x,_ in gshort if x==l) for l in (1,2,3)})
lessonG = collections.Counter(g.split('-')[1] for g in groups)
print('每课核心组数×5=首轮1★最少作答', {k: v*5 for k, v in sorted(lessonG.items())})
json.dump({'gshort': gshort}, open('/tmp/gshort.json', 'w'))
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
out += ['## 零、按分组重算的缺口（现行口径）', '',
        '口径（2026-12-30）：核心 = 要会用、会算、会做；了解 = 史实、人名、数据、阅读栏目、知道就行，学到、问到一次即可，不计缺题。同课里课本顺序相邻的核心点合并成一组（每组最多 3 点，编码不动），组内合计够 5 次算掌握。分层与分组见 `docs/data/chemistry-g9a-kp-tiers.json`。',
        f'核心点 {sum(len(v) for v in groups.values())}，了解点 {len(know | {s for s in idmap if idmap[s]["class"]=="C"})}，分组 {len(groups)}；缺口 {len(gshort)} 处（组×星级），涉及 {len({g for g,_,_ in gshort})} 组。', '',
        '| 组 | 点 | 星级 | 题＋玩 | 还差 |', '|---|---|---|---|---|']
for g, l, n in gshort: out.append(f'| {g} | {", ".join(x[len(PFX):] for x in groups[g])} | {l}★ | {n} | {5-n} |')
out += ['', '每课首轮最少作答（核心组数×5，1★）：' + '、'.join(f'{k} {v*5}' for k, v in sorted(lessonG.items())) + '；最大 30，未超过 36 题。', '']
out += ['## 一、旧口径：按单个点、某星级「题＋玩」不足 5 次（A/B 类，仅供对照）', '',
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
