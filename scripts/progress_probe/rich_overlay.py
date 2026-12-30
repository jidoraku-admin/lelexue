#!/usr/bin/env python3
"""给旧版跑出的进度快照补一层更丰富的自造数据（格式取自各科现行的序列化代码，旧版同格式）。
用法：rich_overlay.py <快照.json>   原地修改。只用自造数据。"""
import json, sys
p = sys.argv[1]
d = json.load(open(p, encoding='utf-8'))
pg, pf = d['progress'], d['prefs']
u = 's-hub-play'

# 语文：三个知识点星星、复习通过时间、经验
g = json.loads(pg[f'chinese.{u}.growth'])
g['xp'] = 200
for i, (kp, stars) in enumerate([('k200', 3), ('k201', 2), ('k202', 1)]):
    g['states'][f'chinese.g3.v1.u01.{kp}'] = {
        'stars': stars,
        'reviews': ['2026-12-29T01:00:00.000Z'] if stars == 3 else [],
        'answers': [[True, False], [True, True], [False, False]][: stars or 1],
    }
pg[f'chinese.{u}.growth'] = json.dumps(g)

# 英语：经验、学过与闯过的关、掌握点
e = json.loads(pf['english.unit1.progress'])
e.update({'xp': 150, 'learned': [1, 2, 3], 'challenged': [1, 2],
          'mastered': ['english.g3.v1.u01.k001']})
# 作答记录与掌握键（englishStartedCount 读的就是这两项）
e['attempts'] = [
    {'questionId': f'english.g3.pep.u01.ch00{i}', 'knowledgePointId': f'english.g3.pep.u01.k00{i}',
     'levelId': 'L1', 'correct': i != 3, 'answeredAt': '2026-12-29T01:0%d:00.000Z' % i}
    for i in (1, 2, 3, 4)]
e['mastered'] = ['english.g3.pep.u01.k001#L1']
pf['english.unit1.progress'] = json.dumps(e)

# 化学：1★/2★ 作答、掌握、2★ 达成时间（复习到期）
c = json.loads(pg[f'chemistry.{u}.progress'])
for kp in ('chemistry.g9.v1.u01.k001', 'chemistry.g9.v1.u01.k002'):
    for lvl in (1, 2):
        c['tallies'].append({'kp': kp, 'level': lvl, 'attempts': 5, 'correct': 5})
c['mastered'].append({'kp': 'chemistry.g9.v1.u01.k001', 'level': 1})
c['reviewPassed'] = ['chemistry.g9.v1.u01.k001']
c['twoStarAt']['chemistry.g9.v1.u01.k002'] = '2026-12-20T01:00:00.000Z'
pg[f'chemistry.{u}.progress'] = json.dumps(c)

# 数学：多学几课
m = json.loads(pg[f'math.{u}.learned.pep.g3a'])
m['lessons'] += [f'math.g3.v1.u01.l0{i}' for i in (2, 3, 4)]
pg[f'math.{u}.learned.pep.g3a'] = json.dumps(m)

# 物理：多学一节、多一个知识点奖励、经验
ch = json.loads(pg[f'physics.{u}.chapters.pep.g8a'])
ch['lessonSteps'].append('ch01-l2:learn')
ch['slices'] = ['p1', 'p2']
ch['bosses'] = [1]
pg[f'physics.{u}.chapters.pep.g8a'] = json.dumps(ch)
ph = json.loads(pg[f'physics.{u}.growth.pep.g8a'])
ph['xp'] = 80
ph['granted'].append('physics.g8.v1.u01.k221#1')
pg[f'physics.{u}.growth.pep.g8a'] = json.dumps(ph)
json.dump(d, open(p, 'w', encoding='utf-8'), ensure_ascii=False)
print('已补自造丰富数据')
