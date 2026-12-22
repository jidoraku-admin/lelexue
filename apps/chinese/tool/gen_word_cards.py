"""CH-95：把教材词语表（docs/planning/textbook-alignment/chinese.md 各课表格）
写成 docs/data/chinese-g3a-word-list.json，并把每课学页的词语卡屏改成本课词语表全部词语。
略读课文、古诗三首等词语表为 0 的课不动。用法：python3 -I tool/gen_word_cards.py
"""
import glob
import json
import os
import re

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')
md = open(f'{ROOT}/docs/planning/textbook-alignment/chinese.md', encoding='utf-8').read()


def split_words(cell):
    return re.sub(r'（\d+）\s*$', '', cell.strip()).split()


words = {}
garden_words = []
for line in md.splitlines():
    m = re.match(r'\| (\d+) [^|]+\| P[^|]*\|([^|]*)\|([^|]*)\|([^|]*)\|', line)
    if m:
        cell = m.group(4).strip()
        if not cell.startswith('—'):
            words[int(m.group(1))] = split_words(cell)
        continue
    m = re.match(r'\| 园地识字加油站 \|[^|]*\|[^|]*\|[^|]*\|([^|]*)\|', line)
    if m:
        garden_words.append(split_words(m.group(1)))

# 语文园地识字加油站词语并入所在单元最后一个精读课（与写字表归属一致）：第 3→8，4→12，7→22，8→25 课
assert len(garden_words) == 4
for host, gw in zip([8, 12, 22, 25], garden_words):
    words[host] = words.get(host, []) + gw
total = sum(len(v) for v in words.values())
assert total == 250, total

out = {
    'source': 'docs/planning/textbook-alignment/chinese.md（统编版三上词语表，逐课）',
    'note': '园地识字加油站词语并入所在单元最后一个精读课（8、12、22、25）。',
    'lessons': {str(k): v for k, v in sorted(words.items())},
}
with open(f'{ROOT}/docs/data/chinese-g3a-word-list.json', 'w', encoding='utf-8') as fh:
    json.dump(out, fh, ensure_ascii=False, indent=1)
    fh.write('\n')

uc = json.load(open(f'{ROOT}/docs/data/chinese-g3a-unit-chars.json', encoding='utf-8'))
lc = {}
for u in uc['units']:
    for l in u['lessons']:
        lc[l['lesson']] = set(l.get('headerChars') or []) | set(l.get('writeGrid') or [])

PAT = re.compile(
    r'("type": "word",\n)([ \t]*)("text": ")[^\n]*(",\n)([ \t]*)("chars": \[)\n(.*?)\n([ \t]*)\]', re.S)

for f in sorted(glob.glob(f'{ROOT}/apps/chinese/assets/tongbian/g3a/chinese-learn-unit*.json')):
    raw = open(f, encoding='utf-8').read()
    d = json.loads(raw)
    # 按出现顺序逐个词语屏替换，保持原文件排版（只改 text 与 chars 两处）
    order = [les['lesson'] for les in d['lessons'] for s in les['screens'] if s['type'] == 'word']
    it = iter(order)

    def repl(m):
        n = next(it)
        if n not in words:
            return m.group(0)
        ws = words[n]
        chars = []
        for w in ws:
            for c in w:
                if c in lc[n] and c not in chars:
                    chars.append(c)
        text = '词语卡（教材词语表）：' + '、'.join(ws) + '。选一个词，说一说你见过的情景。'
        ind = m.group(7).split('"')[0]
        body = ',\n'.join(f'{ind}"{c}"' for c in chars[:8])
        return (m.group(1) + m.group(2) + m.group(3) + text + m.group(4) + m.group(5)
                + m.group(6) + '\n' + body + '\n' + m.group(8) + ']')

    new = PAT.sub(repl, raw)
    with open(f, 'w', encoding='utf-8') as fh:
        fh.write(new)
