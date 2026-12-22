#!/usr/bin/env python3
"""CH-95：写字表 250 字按课归属，并把「本课已有字卡」的会写字写入各课 writeChars。

输入：docs/data/chinese-g3a-char-lists.json（写字表 P112–113）、docs/data/chinese-g3a-unit-chars.json（writeGrid，已含 CH-93 更正）、
      apps/chinese/assets/tongbian/g3a/chinese-learn-unit*.json（charCards）。
输出：docs/data/chinese-g3a-write-chars.json（250 字逐课归属与字卡缺口）；各课 writeChars（逐行文本插入，不重排 JSON）。
规则：无 writeGrid 的课按写字表顺序补入；语文园地识字加油站字挂本单元最后一个精读课（略读课 3、7、9、10、13、19、26 不设听写）。
      听写只用本课已有字卡的字；缺卡字列入输出文件 missingCards，待补卡与读音后再进 writeChars。
用法：python3 apps/chinese/tool/gen_write_chars.py
"""
import glob
import json
import os
import re

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
DATA = os.path.join(ROOT, 'docs', 'data')
LEARN = os.path.join(ROOT, 'apps', 'chinese', 'assets', 'tongbian', 'g3a')

SKIM = {3, 7, 9, 10, 13, 19, 26}
# 无 writeGrid 的课，按写字表顺序补入的字（语文园地字挂本单元最后一个精读课）
FILL = {
    8: '屋板准备等暴哦钻爬漂晒恒圣萌妥轴阁培厘',
    12: '申介绍宗旨占乏',
    22: '螺螃蟹鲤鲫鲨',
    25: '睁眨瞪瞅怒眶呆睹',
}
# 写字表原文与更正后的字（CH-93）
TYPO = {'睛': '晴', '睬': '眯', '威': '咸'}


def load(p):
    with open(p, encoding='utf-8') as f:
        return json.load(f)


def main():
    table = load(os.path.join(DATA, 'chinese-g3a-char-lists.json'))['xiezibiao_p112_p113']
    chars = load(os.path.join(DATA, 'chinese-g3a-unit-chars.json'))
    grid = {}
    for u in chars['units']:
        for l in u['lessons']:
            grid[l['lesson']] = list(l.get('writeGrid') or [])
    for k, v in FILL.items():
        grid[k] += [c for c in v if c not in grid[k]]
    flat = [c for k in sorted(grid) for c in grid[k]]
    assert len(flat) == len(set(flat)) == 250, len(flat)
    assert set(flat) == {TYPO.get(c, c) for c in table}
    assert not any(grid[k] for k in SKIM), 'skim lessons must have no write chars'

    card_of, files = {}, {}
    for f in sorted(glob.glob(os.path.join(LEARN, 'chinese-learn-unit*.json'))):
        files[f] = load(f)
        for l in files[f]['lessons']:
            card_of[l['lesson']] = set(l['charCards'])

    plan, write_of = {}, {}
    for k in sorted(grid):
        own = [c for c in grid[k] if c in card_of[k]]
        miss = [c for c in grid[k] if c not in card_of[k]]
        write_of[k] = own
        plan[str(k)] = {'writeChars': ''.join(grid[k]), 'dictationNow': ''.join(own), 'missingCards': ''.join(miss)}
    out = {
        'source': '写字表 P112–113（docs/data/chinese-g3a-char-lists.json）按课归属；字形更正见 CH-93。只记字，不记教材原文（0003）。',
        'total': 250,
        'inDictation': sum(len(v) for v in write_of.values()),
        'lessons': plan,
    }
    with open(os.path.join(DATA, 'chinese-g3a-write-chars.json'), 'w', encoding='utf-8') as f:
        json.dump(out, f, ensure_ascii=False, indent=2)
        f.write('\n')

    for path, d in files.items():
        lines = open(path, encoding='utf-8').read().split('\n')
        for l in reversed(d['lessons']):
            want = write_of[l['lesson']]
            if not want or 'writeChars' in l:
                continue  # 略读课无；unit1 已有 writeChars 保持不动
            u = len(lines[1]) - len(lines[1].lstrip())  # 每级缩进（单元 1 为 2 格，其余为 1 格）
            pad = ' ' * (3 * u)
            i = next(n for n, s in enumerate(lines) if s == pad + '"lessonId": "%s",' % l['lessonId'])
            end = next(n for n in range(i, len(lines)) if re.fullmatch(' ' * (2 * u) + r'\}(,)?', lines[n]))
            assert lines[end - 1] == pad + '}', (path, l['lessonId'])
            lines[end - 1] = pad + '},'
            block = [pad + '"writeChars": ['] + [pad + ' ' * u + '"%s"%s' % (c, ',' if n < len(want) - 1 else '') for n, c in enumerate(want)] + [pad + ']']
            lines[end:end] = block
        with open(path, 'w', encoding='utf-8') as f:
            f.write('\n'.join(lines))


if __name__ == '__main__':
    main()
