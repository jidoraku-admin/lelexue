#!/usr/bin/env python3
"""把 run_all.sh 各块的 report.json 合并成一份 OUT/REPORT.md（按问题类型分组）。"""
import json, sys, glob, os, collections
out = sys.argv[1]
rows = collections.defaultdict(list)
pages = collections.Counter()
for f in sorted(glob.glob(os.path.join(out, '*/report.json'))):
    part = os.path.basename(os.path.dirname(f))
    d = json.load(open(f, encoding='utf-8'))
    pages[d['viewport']] += d['pages']
    for s in d['states']:
        where = f"{part}/s{s['id']:03d} {' › '.join(s['trail']) or '首页'}"
        for x in s['failed']: rows['资源非 200'].append((where, x))
        for x in s['external']: rows['外部请求'].append((where, x))
        for x in s['pageErrors']: rows['页面异常'].append((where, x))
        for x in s['layout']: rows['版面'].append((where, x))
        for a in s['audio']:
            if a.get('ok') is False: rows['声音播放失败'].append((where, f"{a['src']} {a.get('err','')}"))
md = ['# 最后一轮复查·全站扫描合并报告\n']
md.append('页面数（去重后）：' + '，'.join(f'{k} {v}' for k, v in sorted(pages.items())) + '\n')
for kind in ['资源非 200', '外部请求', '页面异常', '声音播放失败', '版面']:
    items = rows.get(kind, [])
    md.append(f'\n## {kind}（{len(items)}）\n')
    seen = set()
    for where, x in items:
        key = (kind, x if kind != '版面' else x)
        if key in seen: continue
        seen.add(key)
        md.append(f'- {x}　（{where}）')
md.append('\n## 人工项\n\n见各块 report.md 末尾与 docs/planning/final-recheck/checklist.md 的「手动/通关脚本」项。\n')
open(os.path.join(out, 'REPORT.md'), 'w', encoding='utf-8').write('\n'.join(md))
print('合并报告：', os.path.join(out, 'REPORT.md'))
