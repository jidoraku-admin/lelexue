"""CH-50-d：校验第 4-10 章（第 2-8 单元）剧情稿用字，并核对配音清单与剧情稿逐行一致。
用法（仓库根目录）：python3 apps/chinese/tool/check_u2_u8_story.py
"""
import json
import re
import sys

d = json.load(open('docs/data/chinese-g3a-char-lists.json'))
allowed = set(d['shiziBiao_p109_p111'] + d['xiezibiao_p112_p113'])
story = json.load(open('docs/data/chinese-story-u2-u8.json'))
voice = json.load(open('docs/data/chinese-story-u2-u8-voice-manifest.json'))
bad = []
for ch in story['chapters']:
    ex = set(''.join(ch['exempt']))
    for i, line in enumerate(ch['lines'], 1):
        for c in line:
            if re.match(r'[一-鿿]', c) and c not in allowed and c not in ex:
                bad.append((ch['chapter'], i, c))
    vl = [x for x in voice['lines'] if x['chapter'] == ch['chapter']]
    if [x['text'] for x in vl] != ch['lines']:
        bad.append((ch['chapter'], 'voice-mismatch'))
print('chapters', len(story['chapters']), 'voice lines', len(voice['lines']), 'bad', bad)
sys.exit(1 if bad else 0)
