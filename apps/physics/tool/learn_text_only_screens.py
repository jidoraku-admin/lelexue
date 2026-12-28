#!/usr/bin/env python3
"""只读：列出物理「学」里只有文字的屏（PH-IN-157）。
口径：本屏有 figure（册内插图）、simId（可操作演示）或 drag_param 演示算有画面；
只有 compare / step_through（纯文字框）或什么都没有，算「只有文字」。
用法：python3 -I apps/physics/tool/learn_text_only_screens.py
"""
import glob, json, os
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets/pep/g8a/learn')
tot = n = 0
for f in sorted(glob.glob(os.path.join(root, 'ch0*.json'))):
    for l in json.load(open(f, encoding='utf-8'))['lessons']:
        for i, s in enumerate(l['screens']):
            tot += 1
            t = (s.get('visual') or {}).get('template')
            if s.get('figure') or s.get('simId') or t == 'drag_param':
                continue
            n += 1
            print(f"{l['lessonId']}#{i+1} {s['type']} {t or '无'}")
print(f'只有文字的屏：{n} / 共 {tot} 屏')
