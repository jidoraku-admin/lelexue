#!/usr/bin/env python3
"""C-IN-297～299：给 11 个原来没有学习页的点补学页（卡片），并把清单 kp-map 里的 gap 改成有学、有题。幂等。"""
import json, re, collections
L = 'assets/rj/g9a/learn/'; D = 'assets/rj/g9a/data/'
KPMAP = '../../docs/data/chemistry-g9a-kp-map.json'
# (清单点号, 课, 卡片文字, 关键词候选)
CARDS = [
 ('KP-201', 'u01.l1', '闻气体气味（课本 P12）：不能把鼻孔凑到瓶口直接闻，因为有的气体有毒、有刺激性。正确做法是扇闻：用手在瓶口上方轻轻扇动，让极少量气体飘进鼻孔。', ['扇闻', '扇动']),
 ('KP-203', 'u02.l1', 'STS 氩氦刀（课本 P35）：氩氦刀是用氩气使病变组织快速冷冻、再用氦气升温解冻来治疗肿瘤的医疗设备。氩、氦都是稀有气体，了解即可。', ['氩氦刀']),
 ('KP-196', 'u02.l2', '碳、硫、铁在氧气中燃烧（课本 P39～40）：碳＋氧气 点燃→ 二氧化碳；硫＋氧气 点燃→ 二氧化硫；铁＋氧气 点燃→ 四氧化三铁。共同特点：都需要点燃，都是物质与氧气的反应（氧化反应），都放出热量，生成物都只有一种（化合反应）。', ['文字表达式', '共同特点', '四氧化三铁']),
 ('KP-197', 'u02.l3', '过氧化氢制氧（课本 P44～46）：过氧化氢 二氧化锰→ 水＋氧气，二氧化锰是催化剂。两种实验室制氧法比较：加热高锰酸钾要用酒精灯、试管口放一团棉花；过氧化氢溶液加二氧化锰常温就能反应，不需加热，装置和操作更简单、更节能。', ['过氧化氢', '二氧化锰']),
 ('KP-202', 'u03.l2', '资料卡片（课本 P68）：我国化学家张青莲准确测定了铟等多种元素的相对原子质量，他测定的数据被国际采用。了解即可。', ['张青莲']),
 ('KP-198', 'u03.l3', '常见元素名称与符号（课本 P74）：氢 H、氦 He、碳 C、氮 N、氧 O、钠 Na、镁 Mg、铝 Al、硅 Si、磷 P、硫 S、氯 Cl、钾 K、钙 Ca、铁 Fe、铜 Cu、锌 Zn、银 Ag、汞 Hg。元素符号多取自元素拉丁文名称的第一个字母，第二个字母要小写；今天通用的符号由化学家贝采里乌斯倡导，道尔顿当年用的是圆圈符号。', ['元素符号', '贝采里乌斯']),
 ('KP-199', 'u04.l3', '化合价规则（课本 P99）：①化合物里金属元素通常显正价，非金属元素通常显负价；②同一种元素在不同化合物里可以显不同的化合价；③单质里元素的化合价为 0；④化合物里各元素正负化合价的代数和为 0。', ['金属元素', '化合价']),
 ('KP-200', 'u05.l2', '最小公倍数法配平（课本 P119）：以 P＋O₂ → P₂O₅ 为例。①选原子个数相差最多的氧：左边 2、右边 5，最小公倍数是 10；②O₂ 前配 5，P₂O₅ 前配 2；③再配磷，左边 4 个；得 4P＋5O₂ 点燃→ 2P₂O₅；④最后检查两边各原子个数相等。', ['最小公倍数']),
 ('KP-194', 'u06.l1', '金刚石（课本 P128～129）：纯净的金刚石无色透明，是天然存在的最硬的物质。用途：裁玻璃、做钻头，加工成钻石作装饰品，还用于光学涂层与散热材料。', ['金刚石']),
 ('KP-195', 'u06.l1', '石墨（课本 P129）：深灰色，有金属光泽，质软、有滑腻感，能导电，熔点高。用途：做铅笔芯、润滑剂、电极，还有电车上的受电弓滑板。', ['石墨']),
 ('KP-204', 'u07.l2', 'STS 可燃冰（课本 P172）：可燃冰是甲烷等气体与水形成的冰状固体，能燃烧，储量大，我国已在海域试采。开采时要防止甲烷泄漏，因为甲烷是温室气体。了解即可。', ['可燃冰']),
]
idm = {e['mapId']: e['serviceId'] for e in json.load(open('../../docs/data/chemistry-g9a-kp-idmap.json'))['map']}
qs = json.load(open(D + 'chemistry_lesson_questions.json'))['questions']
# 1) 学页卡片：插在本课第一个 check 之前（含 replayScreen 的偏移）
idx = {}
byunit = collections.defaultdict(list)
for _, les, _, _ in CARDS: byunit[les[:3]].append(les)
for u in byunit:
    path = L + 'unit%s.json' % u[1:]
    d = json.load(open(path)); raw = open(path).read()
    for les in d['lessons']:
        lid = les['lessonId'].replace('chemistry.g9.v1.', '')
        mine = [c for c in CARDS if c[1] == lid]
        if not mine: continue
        sc = les['screens']
        ins = next(i for i, s in enumerate(sc) if s['type'] in ('check', 'keypoints'))
        for kp, _, text, _ in mine:
            pos = next((i for i, s in enumerate(sc) if text in s.get('text', '')), None)
            if pos is None:
                if len(sc) >= 10:
                    # 每课最多 10 屏（不累）：已满的课，把补的内容并进它前面最近的一张卡片
                    pos = max(i for i in range(ins) if sc[i]['type'] == 'card')
                    sc[pos]['text'] = sc[pos]['text'] + '\n' + text
                else:
                    sc.insert(ins, {'type': 'card', 'text': text})
                    for s in sc:
                        ck = s.get('check')
                        if ck and ck.get('replayScreen', -1) >= ins: ck['replayScreen'] += 1
                    pos = ins; ins += 1
            idx[kp] = 'learn:%s#%d' % (lid, pos)
    ind = len(raw.split('\n')[1]) - len(raw.split('\n')[1].lstrip())
    json.dump(d, open(path, 'w'), ensure_ascii=False, indent=ind); open(path, 'a').write('\n')
# 2) kp-map
km = json.load(open(KPMAP))
for l in km['lessons']:
    for k in l['kps']:
        c = next((c for c in CARDS if c[0] == k['id']), None)
        if not c: continue
        sid = idm[k['id']]
        mine = [q for q in qs if q['knowledgePointId'] == sid]
        kw = None
        for w in c[3]:
            if sum(1 for q in mine if w in q['prompt'] + ''.join(q['options']) + q['explanation']) >= 2 and w in c[2]:
                kw = [w]; break
        assert kw, (k['id'], 'no kw with >=2 quiz hits')
        k.pop('gap', None); k.pop('gap_note', None)
        k['product'] = {'learn': True, 'quiz': True, 'game': k['product'].get('game', False), 'explain': k['product'].get('explain', False)}
        k['content_ids'] = [idx[k['id']]] + ['quiz:' + q['id'] for q in mine][:8]
        k['kw'] = kw
json.dump(km, open(KPMAP, 'w'), ensure_ascii=False, indent=2); open(KPMAP, 'a').write('\n')
print('ok', idx)
