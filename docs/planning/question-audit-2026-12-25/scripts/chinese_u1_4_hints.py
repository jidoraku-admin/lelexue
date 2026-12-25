# -*- coding: utf-8 -*-
"""学页字屏 hint「X可以组成「Y」」：核对 Y 含 X；并列出每个 hint 词供人工读。python3 -I 运行。"""
import json, re
A = '/home/user/lelexue/apps/chinese/assets/tongbian/g3a/'
bad = 0; n = 0
for u in range(1, 5):
    for ls in json.load(open(A + f'chinese-learn-unit{u}.json', encoding='utf8'))['lessons']:
        for sc in ls['screens']:
            h = sc.get('hint')
            if not h: continue
            for m in re.finditer(r'([^\s；，。「」])可以组成「([^」]+)」', h):
                n += 1
                if m.group(1) not in m.group(2): bad += 1; print('hint 词不含本字', ls['lessonId'], m.group(0))
            # 屏内 chars 与 hint 里的字
            for m in re.finditer(r'([^\s；，。「」])可以组成', h):
                if m.group(1) not in sc['chars']: print('hint 字不在本屏 chars', ls['lessonId'], m.group(1), sc['chars'])
print('hint 条数', n, '不合', bad)
