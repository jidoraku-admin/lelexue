#!/usr/bin/env python3
"""汇总逐课点声音结果：语文（*_flow.json）与数学/物理/化学（*_learn.json）。用法：summarize_learn_audio.py <RECHECK_OUT>
每科列出：计划课数、已点课数、没点到的课（找不到入口/异常）、点了几次声音按钮、几次有声、没响的（课 屏 按钮）、404。"""
import json, glob, os, sys, collections
out = sys.argv[1] if len(sys.argv) > 1 else '/tmp/recheck-out'
rows = collections.OrderedDict()
def add(subj, vp, lesson, screens, sound, bad, note):
    r = rows.setdefault((subj, vp), {'lessons': 0, 'screens': 0, 'clicks': 0, 'good': 0, 'silent': [], 'bad': [], 'skipped': []})
    r['lessons'] += 1; r['screens'] += screens
    if note or screens <= 1: r['skipped'].append(f"{lesson}：{'；'.join(note) or '只到第 1 屏，没往下走'}")
    for x in sound:
        r['clicks'] += 1
        if x.get('good', 0) > 0: r['good'] += 1
        else: r['silent'].append(f"{lesson} 第{x.get('screen', 0) + 1}屏「{x.get('lab')}」点了没出声记录（plays={x.get('plays')}）")
    for b in bad:
        if b not in r['bad']: r['bad'].append(f'{lesson}: {b[:160]}')
for f in sorted(glob.glob(os.path.join(out, '*_flow.json'))):
    vp = '手机' if os.path.basename(f).startswith('mob') else '宽屏'
    for l in json.load(open(f)): add('语文', vp, f"第{l['lesson']}课", l['screens'], l['sound'], l['bad'], l['note'])
for f in sorted(glob.glob(os.path.join(out, '*_learn.json'))):
    d = json.load(open(f)); vp = '手机' if d['viewport'].startswith('360') else '宽屏'
    for l in d['lessons']: add(d['subject'], vp, (l['unit'][:6] + ' ' if l.get('unit') else '') + l['lesson'][:22], l['screens'], l['sound'], l['bad'], l['note'])
    rows.setdefault((d['subject'], vp), {}).update(planned=d.get('planned'))
md = ['# 逐课「学」页点声音汇总\n']
for (s, vp), r in rows.items():
    md.append(f"## {s}（{vp}）：点过 {r.get('lessons', 0)} 课" + (f"，计划 {r['planned']} 课" if r.get('planned') else '') + f"，共 {r.get('screens', 0)} 屏；声音按钮点 {r.get('clicks', 0)} 次，有出声记录 {r.get('good', 0)} 次")
    for k, t in (('bad', '404/横向出屏'), ('silent', '点了没出声记录'), ('skipped', '没走完/没点到')):
        if r.get(k): md.append(f'- {t}（{len(r[k])}）：\n' + '\n'.join('  - ' + x for x in r[k][:25]))
    md.append('')
md.append('注：headless 浏览器没有声卡，「出声记录」=音频 play 成功进入 playing，或 speechSynthesis.speak 被调用；真人耳听另算。')
open(os.path.join(out, 'LEARN_AUDIO.md'), 'w').write('\n'.join(md)); print('\n'.join(md))
