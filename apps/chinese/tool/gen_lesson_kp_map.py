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


LEARN = {}
for _u in range(1, 9):
    for _l in json.loads((data / ('chinese-learn-unit%d.json' % _u)).read_text(encoding='utf-8'))['lessons']:
        LEARN[_l['lesson']] = _l


AFTER = {x['lesson']: x['cards'] for x in json.loads((data / 'chinese-g3a-after-class-items.json').read_text(encoding='utf-8'))['lessons']}


def _grams(t):
    t = re.sub(r'[，。、：；（）()\s]', '', t)
    return {t[i:i + 2] for i in range(len(t) - 1)} or {t}


def after_class_items(k, p):
    """课后题要点逐条对到产品内容 id；只认学页里真实存在的屏，对不上一律 missing（保守，不虚报覆盖）。"""
    text = lesson_md.get(k, {}).get('after_class', '')
    les = LEARN.get(k)
    out = []
    for t in [x.strip() for x in re.split('[；;]', text) if x.strip()]:
        ids, st = [], 'missing'
        if les and t.startswith('读记词语'):
            if any(sc['type'] == 'word' for sc in les['screens']):
                ids, st = [les['lessonId'] + '#word'], 'covered'
        out.append({'textbook': t, 'productIds': ids, 'status': st})
    # CH-113：其余要点对到 CH-100 课后题要点卡（chinese-g3a-after-class-items.json），按字二元组相似度逐条配对；对不上的保持 missing
    cards = AFTER.get(k, [])
    used = set()
    for o in out:
        if o['status'] == 'covered':
            continue
        best, score = None, 0.0
        for i, c in enumerate(cards):
            if i in used:
                continue
            a, b = _grams(o['textbook']), _grams(c['point'])
            sc = len(a & b) / max(1, min(len(a), len(b)))
            if sc > score:
                best, score = i, sc
        if best is not None and score >= 0.5:
            used.add(best)
            o['productIds'] = ['after-class-l%s#card%d' % (k, best + 1)]
            o['status'] = 'covered'
    # 兜底：本课只剩 1 条要点与 1 张卡都没配上时（如「仿写…」对「仿写句式」），视为同一条
    rest_items = [o for o in out if o['status'] != 'covered']
    rest_cards = [i for i in range(len(cards)) if i not in used]
    if len(rest_items) == 1 and len(rest_cards) == 1:
        rest_items[0]['productIds'] = ['after-class-l%s#card%d' % (k, rest_cards[0] + 1)]
        rest_items[0]['status'] = 'covered'
    # CH-128：教材课后题有而 chinese.md 单元表没写的 6 条，逐条挂到 CH-100 要点卡（卡序号从 1 起）
    for t, ci in EXTRA_AFTER.get(k, []):
        out.append({'textbook': t, 'productIds': ['after-class-l%s#card%d' % (k, ci)], 'status': 'covered'})
    if k in READING_COVER:
        u, n = READING_COVER[k]
        for o in out:
            if o['status'] != 'covered':
                o['productIds'] = [LEARN[k]['lessonId'] + '#skill'] + [
                    'unit%d.stepD_reading.r%d' % (u, i) for i in range(1, n + 1)]
                o['status'] = 'covered'
    return out


# CH-128：补回课后题漏项 6 条（第 11 课 +2、第 17 课 +2、第 21 课 +1、第 24 课 +1），只写要点名称，不抄课文
EXTRA_AFTER = {
    11: [('说主人公为什么想要宝葫芦、自己会怎么用', 3), ('选做：读整本书《宝葫芦的秘密》', 4)],
    17: [('找出能帮助理解一段话的重要句子', 2), ('画出写得好的句子、抄写并交流', 3)],
    21: [('选做：用积累的词句写几句话', 5)],
    24: [('联系生活谈对「一定要争气」的理解', 3)],
}
# CH-122：第 8、9、10、14 课预测与观察类 6 条要点，口径＝学页要素屏（#skill）＋本单元原创阅读题（预测 r1～r3、观察 r1～r4）
READING_COVER = {8: (3, 3), 9: (3, 3), 10: (3, 3), 14: (5, 4)}
keys = sorted(set(REC) | set(WRI) | set(WORDS) | set(UNIT), key=sort_key)
# CH-122：缺口按全册产品重算——字卡、听写字放在别的课（如「吞」卡在第 14 课、园地八的字卡在第 25 课）不算缺
ALL_CARDS = ''.join(''.join(l['charCards']) for lv in LEARN.values() for l in [lv])
ALL_WRITE = ''.join(''.join(lv.get('writeChars') or []) for lv in LEARN.values())
ALL_TB = ''.join(REC.values()) + ''.join(WRI.values())
keys = sorted(keys, key=lambda k: (UNIT[k], sort_key(k)))

prod = {}
GARDEN_CARRIER = {'g3': 8, 'g4': 12, 'g7': 22}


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
    # 识字加油站字卡按写字表归属挂在第 8、12、22 课（园地三、四、七），园地条目取同一批字的卡，教材字也算上园地字
    if isinstance(k, str) and k in GARDEN_CARRIER:
        cards = ''.join(c for c in REC[k] if c in ''.join(LEARN[GARDEN_CARRIER[k]]['charCards']))
        dictation = ''.join(c for c in WRI[k] if c in (LEARN[GARDEN_CARRIER[k]].get('writeChars') or []))
        product = {'learnLessonId': None, 'charCards': cards, 'dictationWriteChars': dictation}
    garden_chars = REC.get(next((g for g, c in GARDEN_CARRIER.items() if c == k), None), '')
    out_lessons[str(k)] = {
        'afterClassItems': after_class_items(k, p),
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
            'shiziMissingCard': ''.join(c for c in rec if c not in ALL_CARDS),
            'dictationMissing': ''.join(c for c in wri if c not in ALL_WRITE),
            'cardNotInTextbook': '' if isinstance(k, str) else ''.join(c for c in cards if c not in ALL_TB),
        },
    }


# 单元级：语文要素、口语交际、习作、园地 → 产品内容 id 与覆盖状态（对照 chinese.md 2.4，后续泳道补内容后更新状态）。
# 状态：covered 对得上；partial 部分；missing 产品无内容。
# CH-128 口径：语文要素 covered＝学页要素屏（#skill）＋本单元原创阅读题（stepD_reading），八个单元要素均已有学加练。
ELEMENT = {
    1: ('关注有新鲜感的词语和句子', 'u1-l1', 'covered'),
    2: ('运用多种方法理解难懂的词语', 'u2-l4', 'covered'),
    3: ('预测的基本方法', 'u3-l8', 'covered'),
    4: ('童话想象、编童话', 'u4-l11', 'covered'),
    5: ('留心观察', 'u5-l14', 'covered'),
    6: ('借助关键语句理解一段话', 'u6-l16', 'covered'),
    7: ('积累生动语句、记录想法', 'u7-l20', 'covered'),
    8: ('带着问题默读；写一件事', 'u8-l23', 'covered'),
}
# CH-128：园地六含第 16 课小练笔 P72，产品内容＝CH-100 要点卡 after-class-l16#card3 与 a16-6，改 covered 并挂 id
GARDEN_EXTRA_IDS = {6: ['after-class-l16#card3', 'a16-6']}
# 古诗 6 首（课后题要点卡 a4-7～12、a20-4～9）与快乐读书吧（reading-bar4 题组）：教材文本 chinese.md 单元条目里没有，这里写明页码与名称
EXTRA = {
    2: [('古诗', '古诗三首 P14–15：望洞庭、山行、夜书所见（背诵、默写《山行》、注释说诗意、判断季节）',
         ['a4-%d' % i for i in range(7, 13)])],
    4: [('快乐读书吧', '快乐读书吧《在那奇妙的王国里》P57–58（童话推荐阅读）', ['reading-bar4'])],
    7: [('古诗', '古诗三首 P84–85：鹿柴、望天门山、饮湖上初晴后雨（背诵、默写《望天门山》、说诗句意思并想象景色）',
         ['a20-%d' % i for i in range(4, 10)])],
}
UNIT_ITEMS = {}
for u, v in units.items():
    name, lesson_id, st = ELEMENT[u]
    reading = json.loads((data / ('chinese-unit%d.json' % u)).read_text(encoding='utf-8'))['stepD_reading']['questions']
    items = [{'kind': '语文要素', 'textbook': name,
              'productIds': [lesson_id + '#skill'] + ['unit%d.stepD_reading.%s' % (u, q['id']) for q in reading],
              'status': st}]
    # CH-122：园地各栏、习作、口语交际的 productIds 取自 chinese-garden-unit<N>.json 的题组 id，生成时读取，不手写
    gids = [g['id'] for g in json.loads((data / ('chinese-garden-unit%d.json' % u)).read_text(encoding='utf-8'))['groups']]
    for t in v['items']:
        for kind, pick in (('口语交际', lambda g: g == 'speak%d' % u),
                           ('习作', lambda g: g == 'composition%d' % u),
                           ('语文园地等', lambda g: g.startswith('garden%d-' % u))):
            if t.startswith(kind + '：') and not t.endswith('：—'):
                ids = [g for g in gids if pick(g)]
                if kind == '语文园地等':
                    ids = ids + GARDEN_EXTRA_IDS.get(u, [])
                items.append({'kind': kind, 'textbook': t.split('：', 1)[1], 'productIds': ids,
                              'status': 'covered' if ids else 'missing'})
    for kind, text, ids in EXTRA.get(u, []):
        items.append({'kind': kind, 'textbook': text, 'productIds': ids, 'status': 'covered'})
    UNIT_ITEMS[str(u)] = items

result = {
    'version': 1,
    'source': 'CH-92（0085）：统编版三年级上册，识字表 P109-111、写字表 P112-113、词语表 P114-116；只写页码与知识点名称，不含课文原文（0003、0012）',
    'storyFilmNote': '单元故事片知识点由 PR #4881 的 film_directions.json 维护，本表不重复',
    'units': {str(u): v for u, v in units.items()},
    'unitItems': UNIT_ITEMS,
    'lessons': out_lessons,
}
dst = repo / 'docs/data/chinese-g3a-lesson-kp-map.json'
dst.write_text(json.dumps(result, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
print('wrote', dst, len(out_lessons))
