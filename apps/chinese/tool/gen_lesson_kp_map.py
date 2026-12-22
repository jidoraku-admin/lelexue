"""生成 docs/data/chinese-g3a-lesson-kp-map.json（CH-92，0085）。

课 → 识字表字、写字表字、词语表词、课后题要点、语文要素、习作、口语交际、园地各栏（带印刷页码）
   → 产品内容 id（学页、字卡、听写、配对/偏旁/找字、选词、迁移、讲解片）。
教材侧：字、词取自 docs/planning/textbook-alignment/tools/chinese_tb.py（识字表 P109-111、写字表 P112-113、词语表 P114-116）；
课文页码、课后题、单元要素等取自 docs/planning/textbook-alignment/chinese.md 第一节的表格。
产品侧：取自 apps/chinese/assets/tongbian/g3a/。故事片知识点由 film_directions.json 维护（PR #4881），这里不重复。
教材原文不进产品（0003、0012），只写页码与知识点名称。
用法：python3 -I tool/gen_lesson_kp_map.py（相对 apps/chinese）
"""
import json
import pathlib
import re
import runpy

root = pathlib.Path(__file__).resolve().parent.parent
repo = root.parent.parent
tb = runpy.run_path(str(repo / 'docs/planning/textbook-alignment/tools/chinese_tb.py'), run_name='tb')
REC, WRI, WORDS, UNIT, TITLE = tb['REC'], tb['WRI'], tb['WORDS'], tb['UNIT'], tb['TITLE']
data = root / 'assets/tongbian/g3a'
md = (repo / 'docs/planning/textbook-alignment/chinese.md').read_text(encoding='utf-8')
sec = md.split('## 一 教材知识点清单', 1)[1].split('## 二 ', 1)[0]

units, lesson_md = {}, {}
cur = None
for line in sec.splitlines():
    m = re.match(r'### 第 (\d) 单元（P(\d+)）', line)
    if m:
        cur = int(m.group(1))
        units[cur] = {'page': int(m.group(2)), 'items': []}
        continue
    if cur and line.startswith('- '):
        units[cur]['items'].append(line[2:].strip())
        continue
    if cur and line.startswith('|'):
        c = [x.strip() for x in line.strip().strip('|').split('|')]
        m2 = re.match(r'(\d+) (.+)', c[0])
        if m2 and len(c) == 6:
            lesson_md[int(m2.group(1))] = {'pages': c[1], 'after_class': c[5]}


def sort_key(k):
    return (1, int(k[1:])) if isinstance(k, str) else (0, k)


keys = sorted(set(REC) | set(WRI) | set(WORDS) | set(UNIT), key=sort_key)
keys = sorted(keys, key=lambda k: (UNIT[k], sort_key(k)))

prod = {}


def add(les, key, val):
    prod.setdefault(les, {}).setdefault(key, []).append(val)


for u in range(1, 9):
    L = json.loads((data / ('chinese-learn-unit%d.json' % u)).read_text(encoding='utf-8'))
    for l in L['lessons']:
        prod.setdefault(l['lesson'], {}).update(
            learnLessonId=l['lessonId'], cardChars=list(l['charCards']), writeChars=l.get('writeChars') or [])
    U = json.loads((data / ('chinese-unit%d.json' % u)).read_text(encoding='utf-8'))
    for p in U['stepA_match']['pairs']:
        add(p['lesson'], 'matchIds', p['id'])
    cp = U['stepB_cardplay']
    for c in [cp['start']] + cp['hand']:
        add(c['lesson'], 'radicalIds', c['id'])
    fl = U['stepC_falling']
    for c in fl['targets'] + fl['distractors']:
        add(c['lesson'], 'fallingIds', c['id'])
    for g in fl.get('lessonGroups', []):
        for c in g['targets'] + g['distractors']:
            add(g['lesson'], 'fallingIds', c['id'])
    for q in U['stepSentenceFill']['questions']:
        add(q['lesson'], 'sentenceFillIds', q['id'])
    for q in U['stepTransfer']['questions']:
        add(q['lesson'], 'transferIds', q['id'])
clips = json.loads((data / 'chinese-explain-clips.json').read_text(encoding='utf-8'))['clips']
for c in clips:
    for lid in ([c['lessonId']] if 'lessonId' in c else c.get('lessonIds', [])):
        add(int(lid.split('-l')[1]), 'explainClipIds', c['id'])

LIST_KEYS = ('matchIds', 'radicalIds', 'fallingIds', 'sentenceFillIds', 'transferIds', 'explainClipIds')
out_lessons = {}
for k in keys:
    rec, wri = REC.get(k, ''), WRI.get(k, '')
    p = prod.get(k, {})
    cards = ''.join(p.get('cardChars', []))
    dictation = ''.join(p.get('writeChars', []))
    product = {'learnLessonId': p.get('learnLessonId'), 'charCards': cards, 'dictationWriteChars': dictation}
    for n in LIST_KEYS:
        if n in p:
            product[n] = p[n]
    out_lessons[str(k)] = {
        'title': TITLE.get(k),
        'unit': UNIT[k],
        'textbook': {
            'pages': lesson_md.get(k, {}).get('pages', '语文园地识字加油站' if isinstance(k, str) else ''),
            'shiziBiao': rec,
            'xieziBiao': wri,
            'ciyuBiao': WORDS.get(k, '').split(),
            'afterClass': lesson_md.get(k, {}).get('after_class', ''),
        },
        'product': product,
        # 逐字比对：教材表有而产品没有 / 产品字卡有而教材识字表与写字表都没有
        'gaps': {
            'shiziMissingCard': ''.join(c for c in rec if c not in cards),
            'dictationMissing': ''.join(c for c in wri if c not in dictation),
            'cardNotInTextbook': '' if isinstance(k, str) else ''.join(c for c in cards if c not in rec + wri),
        },
    }

result = {
    'version': 1,
    'source': 'CH-92（0085）：统编版三年级上册，识字表 P109-111、写字表 P112-113、词语表 P114-116；只写页码与知识点名称，不含课文原文（0003、0012）',
    'storyFilmNote': '单元故事片知识点由 PR #4881 的 film_directions.json 维护，本表不重复',
    'units': {str(u): v for u, v in units.items()},
    'lessons': out_lessons,
}
dst = repo / 'docs/data/chinese-g3a-lesson-kp-map.json'
dst.write_text(json.dumps(result, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
print('wrote', dst, len(out_lessons))
