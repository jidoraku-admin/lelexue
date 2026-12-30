#!/usr/bin/env python3
"""核心/了解分层与掌握分组（格式同化学 kp-tiers，见 packages/shared MasteryTiers）。
输入：docs/data/physics-g8a-kp-idmap.json（class A=核心；B/C=了解）、physics-g8a-lesson-kp-map.json（每点的题）。
输出：docs/data/physics-g8a-kp-tiers.json、assets/pep/g8a/data/kp-tiers.json、docs/planning/mastery-audit/physics-kp-coverage.md
分组规则：同一课内、同一种「会做的事」，每组 ≤3 点，编码不动；不是只看题目重合。
用法：python3 apps/physics/tool/kp_tiers.py
"""
import json, shutil
from pathlib import Path
R = Path(__file__).resolve().parents[3]
idm = {e['mapId']: e for e in json.load(open(R / 'docs/data/physics-g8a-kp-idmap.json'))['map']}
kmap = json.load(open(R / 'docs/data/physics-g8a-lesson-kp-map.json'))
qmap = json.load(open(R / 'docs/data/physics-g8a-kp-question-map.json'))['questions']
byref = {}
for q, v in qmap.items():
    for r in [v['main'], v['second']] + v.get('also', []):
        if r: byref.setdefault(r, set()).add(q)
pts = {p['ref']: p for ch in kmap['chapters'] for l in ch['lessons'] for p in l['points']}
G = [
 ('单位与换算', ['1.1.1', '1.1.2', '1.1.6']), ('刻度尺的读数与使用', ['1.1.3', '1.1.4', '1.1.11']), ('误差', ['1.1.8']),
 ('机械运动与参照物判断', ['1.2.1', '1.2.2']), ('参照物选择与相对性', ['1.2.3', '1.2.4']),
 ('比较快慢与速度公式单位', ['1.3.1', '1.3.2', '1.3.3']), ('匀速、变速与曲直线分类', ['1.3.4', '1.3.5', '1.3.6']), ('平均速度及其计算', ['1.3.7', '1.3.8']),
 ('测速原理与区间测速', ['1.4.1', '1.4.2']), ('斜面小车测平均速度', ['1.4.3', '1.4.4']),
 ('振动发声与传声需介质', ['2.1.1', '2.1.3']), ('各介质传声与声波', ['2.1.4', '2.1.5']), ('声速与回声', ['2.1.6', '2.1.7', '2.1.9']),
 ('音调与频率', ['2.2.1', '2.2.2', '2.2.3']), ('响度与音色', ['2.2.6', '2.2.7', '2.2.8']),
 ('声传递信息的实例', ['2.3.1', '2.3.2', '2.3.4']), ('回声测距', ['2.3.3', '2.3.8']), ('声传递能量', ['2.3.6', '2.3.7']),
 ('噪声与分贝', ['2.4.1', '2.4.3']), ('声级、危害', ['2.4.4', '2.4.5']), ('控制噪声', ['2.4.6', '2.4.7']),
 ('隔音方案设计', ['2.5.1', '2.5.2']), ('隔音测试与评价', ['2.5.3', '2.5.4']),
 ('温度与温度计原理', ['3.1.1', '3.1.2']), ('摄氏温度与温度计使用', ['3.1.3', '3.1.4', '3.1.5']),
 ('物态变化与熔化实验', ['3.2.1', '3.2.2', '3.2.3']), ('晶体、熔点与吸放热', ['3.2.4', '3.2.5', '3.2.7']),
 ('沸腾', ['3.3.2', '3.3.3', '3.3.6']), ('蒸发', ['3.3.8', '3.3.9', '3.3.10']), ('液化', ['3.3.11', '3.3.12', '3.3.13']),
 ('升华与凝华现象', ['3.4.1', '3.4.2', '3.4.3']), ('吸放热与水的三态循环', ['3.4.4', '3.4.5', '3.4.6']),
 ('厨房现象归类与小火', ['3.5.1', '3.5.2']), ('烫伤避让与改进建议', ['3.5.3', '3.5.4']),
 ('直线传播与光线', ['4.1.2', '4.1.3']), ('影子与小孔成像', ['4.1.5', '4.1.6']),
 ('反射现象、镜面与漫反射', ['4.2.1', '4.2.2', '4.2.6']), ('反射定律与光路可逆', ['4.2.3', '4.2.4', '4.2.5']),
 ('平面镜成像', ['4.3.1', '4.3.2', '4.3.3']),
 ('折射现象与规律', ['4.4.1', '4.4.2', '4.4.3']), ('垂直入射、可逆与池水变浅', ['4.4.4', '4.4.5', '4.4.6']),
 ('色散与彩虹', ['4.5.1', '4.5.2']), ('色光三原色', ['4.5.3']),
 ('透镜与焦点', ['5.1.1', '5.1.3', '5.1.5']),
 ('照相机与投影仪成像性质', ['5.2.1', '5.2.2']), ('放大镜与实像虚像', ['5.2.3', '5.2.4']),
 ('物距与像的虚实大小', ['5.3.1', '5.3.2']), ('成像规律与物距像距', ['5.3.3', '5.3.4', '5.3.5']),
 ('眼睛成像与调节', ['5.4.1', '5.4.2', '5.4.3']), ('近视远视与矫正', ['5.4.4', '5.4.5']),
 ('望远镜原理与视角', ['5.5.1', '5.5.2']), ('倍率、选镜与制作', ['5.5.3', '5.5.4', '5.5.5']),
 ('质量及其单位', ['6.1.1', '6.1.2']), ('托盘天平的使用', ['6.1.5', '6.1.6', '6.1.7']),
 ('探究质量与体积、密度定义', ['6.2.1', '6.2.2']), ('密度单位与密度表', ['6.2.3', '6.2.4']), ('密度计算与性质', ['6.2.5', '6.2.6']),
 ('量筒的使用与测体积', ['6.3.1', '6.3.3']), ('测盐水与小石块密度', ['6.3.2', '6.3.4']),
 ('由密度求质量与体积', ['6.4.1', '6.4.2']), ('鉴别物质与选材', ['6.4.3', '6.4.4']),
 # PH-IN-201～204 复核新增的核心点：同课、新的「会做的事」，追加在末尾，已有分组编号不变。
 ('反射作图与改善反光', ['4.2.8']), ('制作潜望镜并画光路', ['4.3.6']),
]
core = {m for m, e in idm.items() if e['class'] == 'A'}
used = [m for _, ms in G for m in ms]
assert len(used) == len(set(used)), 'duplicate'
assert set(used) == core, (core - set(used), set(used) - core)
for _, ms in G: assert len(ms) <= 3 and len({m.rsplit('.', 1)[0] for m in ms}) == 1
sid = lambda m: idm[m]['serviceId']
groups = {f'g{i+1:02d}': {'name': n, 'members': [sid(m) for m in ms]} for i, (n, ms) in enumerate(G)}
aware = sorted(sid(m) for m, e in idm.items() if e['class'] != 'A')
out = {'subject': 'physics', 'edition': 'pep-g8a',
       'note': '核心/了解分层与掌握分组（编码不动；格式见 packages/shared MasteryTiers）；由 apps/physics/tool/kp_tiers.py 生成',
       'aware': aware, 'groups': groups}
txt = json.dumps(out, ensure_ascii=False, indent=1)
(R / 'docs/data/physics-g8a-kp-tiers.json').write_text(txt)
(R / 'apps/physics/assets/pep/g8a/data/kp-tiers.json').write_text(txt)
rows = []; short = []; zero = []
for i, (n, ms) in enumerate(G):
    qs = set(); per = {}
    for m in ms:
        q = byref.get(m, set()); per[m] = len(q); qs |= q
        if not q: zero.append(m)
    rows.append((f'g{i+1:02d}', n, ms, per, len(qs)))
    if len(qs) < 5 or any(not byref.get(m) for m in ms): short.append((f'g{i+1:02d}', n, ms, len(qs)))
md = ['# 物理知识点题量表（按分组，PH-IN-201 前置）', '',
      '口径（2026-12-30）：核心 = 要会用、会算、会做（idmap 类别 A，%d 点）；了解 = 史实、数据、阅读栏目、小资料（类别 B/C，%d 点，学到、问到一次即可，不计缺题）。' % (len(core), len(aware)),
      '分组 %d 组：同课内同一种「会做的事」，每组 ≤3 点，编码不动；判定同共用件 MasteryTiers：组内合计 ≥5 次作答、组内每点至少答过 1 次。' % len(G), '',
      '**数的是什么**：每组「题」= 逐题人工判定（docs/data/physics-g8a-kp-question-map.json，主点、次点、also 各算）挂到组内各点的不同题目数（同一题挂组内多点只算一次）。**小游戏作答未计入**：小游戏题目没有逐题标 kp 字段，其过关考验题取自同一批题库（已在题数里），其他操作式游戏的作答不能折算到点，待 PH-IN-196 给每题标 kp 后重算。因此下表缺口是上限，不是最终缺口。', '',
      '核心点 %d 个、分组 %d 组；题数 <5 或组内有点完全没有题的组 %d 个（下表）。' % (len(core), len(G), len(short)), '',
      '## 题数不足 5 的组', '', '| 组 | 名称 | 点 | 各点题数 | 组内不同题数 | 还差 |', '|---|---|---|---|---|---|']
for g, n, ms, c in short:
    per = next(r[3] for r in rows if r[0] == g)
    md.append(f'| {g} | {n} | {", ".join(ms)} | {"/".join(str(per[m]) for m in ms)} | {c} | {max(0, 5-c)}{"；无题的点：" + ", ".join(m for m in ms if not byref.get(m)) if any(not byref.get(m) for m in ms) else ""} |')
md += ['', '## 全部分组', '', '| 组 | 名称 | 点 | 组内不同题数 |', '|---|---|---|---|']
for g, n, ms, per, c in rows: md.append(f'| {g} | {n} | {", ".join(ms)} | {c} |')
(R / 'docs/planning/mastery-audit').mkdir(parents=True, exist_ok=True)
(R / 'docs/planning/mastery-audit/physics-kp-coverage.md').write_text('\n'.join(md) + '\n')
print('core', len(core), 'aware', len(aware), 'groups', len(G), 'short', len(short), 'need', sum(max(0, 5 - c) for *_, c in short), 'zero', zero)
