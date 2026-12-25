# -*- coding: utf-8 -*-
"""语文 第5～8单元 题目全量脚本核对（只读）。运行：python3 -I chinese_u5-8.py [--dump]
覆盖：chinese-unit5..8.json（字音配对/偏旁牌/找字/句中选词/举一反三/阅读）、
chinese-unit5..8-wordchain-items.json、chinese-learn-unit5..8.json（小检查/字卡）、
chinese-garden-unit5..8.json、chinese-g3a-textbook-point-items.json（u5-8 与 sy/pb6-8 组）、
chinese-g3a-after-class-items.json（14-26 课）、chinese-g3a-spot-items.json（u5-8）。
基线：docs/data/chinese-g3a-char-lists.json（识字/写字表）与 docs/planning/textbook-alignment/tools/chinese_tb.py 的
逐课表（本脚本内嵌副本，避免 import）。
"""
import json, os, re, sys, collections

ROOT = '/home/user/lelexue'
A = ROOT + '/apps/chinese/assets/tongbian/g3a/'
J = lambda f: json.load(open(f, encoding='utf-8'))

# ---------- 教材基线（来自 chinese_tb.py 的逐课表） ----------
REC = {14: "舱啦鹦鹉衔", 15: "蒲英耍茸欠拢", 16: "饶优崖参懒划威武插栖厚粪辈", 17: "滨胳臂滩睬载逢",
       18: "兴融侧欣封浸乳梢宿舍药眠", 19: "贸愧仅议政府赠幻焰澳扮角", 20: "返苔亦抹宜",
       21: "妙奏呢喃激伟充击器汇哩", 22: "麻旋序贞姿笋超凡俗奥秘", 23: "司皆弃", 24: "裕差均资欧洲授项验构耐励",
       25: "棒大血硝危险势瓦帘担迅速夺秒", 26: "瓷赵抗束缸还顿灶沾禁锅侦"}
GARDEN_REC = {7: "螺螃蟹鲤鲫鲨", 8: "睁眨瞪瞅怒眶呆睹"}  # 园地识字加油站（产品并入 22、25 课）
REC[22] += GARDEN_REC[7]
REC[25] += GARDEN_REC[8]
WRI = {14: "搭亲祖披摇停羽翠蓝静悄吞捕", 15: "蒲英盛耍使劲脸欠朝钓察拢喜", 16: "景优淡浅底岩鹿划布茂密厚料",
       17: "滨棕帆灰跟渔壳睬院透除踩", 18: "抽封严挡坛显苍药材软刮捉", 20: "返望断楚至岸孤饮亦欲抹宜",
       21: "妙奏琴柔感充威器汇鸣塘", 22: "虾昆仅序荣枯姿态刺梨部奥秘螺螃蟹鲤鲫鲨", 23: "司登跌皆弃持击",
       24: "念差考试均退努单留度奋", 25: "棒伤陆血取盘匆医迅速夺秒睁眨瞪瞅怒眶呆睹"}
WORDS = {14: "母亲 外祖父 船夫 羽毛 翠绿 静悄悄 翠鸟 捕鱼", 15: "草地 蒲公英 盛开 玩耍 一本正经 使劲 钓鱼 观察 合拢 张开 喜爱",
         16: "风景 优美 物产 交错 岩石 鹿角 成群结队 布满 条纹 周身 皮球 茂密 肥料 祖国 事业 发展",
         17: "海滨 街道 交界 水平线 机帆船 来来往往 朝阳 渔民 贝壳 理睬 汽笛 出海 银光闪闪 庭院 散发 打扫 干净",
         18: "东北 密密层层 严严实实 视线 山谷 起来 照射 各种各样 花坛 显得 苍翠 药材 捕捉 野兔 景色 宝库",
         21: "大自然 美妙 音乐家 手风琴 歌手 感受 温柔 合奏 充满 威力 乐器 屋顶 河流 轻快 合唱 水塘",
         22: "昆虫 万物 沉思 搬家 井然有序 精神 植物 千姿百态 鲜美 池塘 秋高气爽 倒映 游玩 画册 无穷 奥秘 无尽 田螺 螃蟹 鲤鱼 鲫鱼 鲨鱼",
         24: "生物 从事 成就 学期 考试 平均 再三 同意 难得 值班 努力 满分 国家 地位 环节 难度 刻苦 兴奋",
         25: "手术台 阵地 战斗 打响 当头一棒 伤员 陆续 血丝 匆匆 医生 转告 赶忙 迅速 争分夺秒 连续 怒目圆睁 眨眼 眼眶 目瞪口呆 耳闻目睹"}
WORDS = {k: v.split() for k, v in WORDS.items()}
UNIT_L = {5: [14, 15], 6: [16, 17, 18, 19], 7: [20, 21, 22], 8: [23, 24, 25, 26]}
ALL_REC = ''.join(REC.values()); ALL_WRI = ''.join(WRI.values())
ALL_BOOK = set(ALL_REC + ALL_WRI)
# 前 1-4 单元字（提前/滞后判断用，只含识字+写字表，来自 char-lists）
CL = J(ROOT + '/docs/data/chinese-g3a-char-lists.json')
BOOK_ALL = set(CL['shiziBiao_p109_p111'] + CL['xiezibiao_p112_p113'])
COMMON = set(J(ROOT + '/docs/data/chinese-story-common-chars.json')['chars'])

# 本脚本作者按教材识字表/写字表人工整理的读音（多音字取本课读法；括号内为可接受的其他读法）
PY = {}
def _p(s):
    for tok in s.split():
        PY[tok[0]] = tok[1:].split('/')
_p("舱cāng 啦lā 鹦yīng 鹉wǔ 衔xián 搭dā 亲qīn 祖zǔ 披pī 摇yáo 停tíng 羽yǔ 翠cuì 蓝lán 静jìng 悄qiāo/qiǎo 吞tūn 捕bǔ "
   "蒲pú 英yīng 耍shuǎ 茸róng 欠qiàn 拢lǒng 盛shèng 使shǐ 劲jìn 脸liǎn 朝cháo/zhāo 钓diào 察chá 喜xǐ "
   "饶ráo 优yōu 崖yá 参shēn/cān/cēn 懒lǎn 划huá 威wēi 武wǔ 插chā 栖qī 厚hòu 粪fèn 辈bèi 景jǐng 淡dàn 浅qiǎn 底dǐ 岩yán 鹿lù 布bù 茂mào 密mì 料liào "
   "滨bīn 胳gē 臂bei/bì 滩tān 睬cǎi 载zài 逢féng 棕zōng 帆fān 灰huī 跟gēn 渔yú 壳ké/qiào 院yuàn 透tòu 除chú 踩cǎi "
   "兴xīng 融róng 侧cè 欣xīn 封fēng 浸jìn 乳rǔ 梢shāo 宿sù 舍shè 药yào 眠mián 抽chōu 严yán 挡dǎng 坛tán 显xiǎn 苍cāng 材cái 软ruǎn 刮guā 捉zhuō "
   "贸mào 愧kuì 仅jǐn 议yì 政zhèng 府fǔ 赠zèng 幻huàn 焰yàn 澳ào 扮bàn 角jué/jiǎo "
   "返fǎn 苔tái 亦yì 抹mǒ 宜yí 望wàng 断duàn 楚chǔ 至zhì 岸àn 孤gū 饮yǐn 欲yù "
   "妙miào 奏zòu 呢ní/ne 喃nán 激jī 伟wěi 充chōng 击jī 器qì 汇huì 哩lī/lǐ/li 琴qín 柔róu 感gǎn 鸣míng 塘táng "
   "麻má 旋xuán 序xù 贞zhēn 姿zī 笋sǔn 超chāo 凡fán 俗sú 奥ào 秘mì 虾xiā 昆kūn 荣róng 枯kū 态tài 刺cì 梨lí 部bù 螺luó 螃páng 蟹xiè 鲤lǐ 鲫jì 鲨shā "
   "司sī 皆jiē 弃qì 登dēng 跌diē 持chí "
   "裕yù 差chà/chā/chāi/cī 均jūn 资zī 欧ōu 洲zhōu 授shòu 项xiàng 验yàn 构gòu 耐nài 励lì 念niàn 考kǎo 试shì 退tuì 努nǔ 单dān 留liú 度dù 奋fèn "
   "棒bàng 大dài/dà 血xuè/xiě 硝xiāo 危wēi 险xiǎn 势shì 瓦wǎ 帘lián 担dān/dàn 迅xùn 速sù 夺duó 秒miǎo 伤shāng 陆lù 取qǔ 盘pán 匆cōng 医yī "
   "睁zhēng 眨zhǎ 瞪dèng 瞅chǒu 怒nù 眶kuàng 呆dāi 睹dǔ "
   "瓷cí 赵zhào 抗kàng 束shù 缸gāng 还huán/hái 顿dùn 灶zào 沾zhān 禁jīn/jìn 锅guō 侦zhēn")

out = []
def P(*a):
    out.append(' '.join(str(x) for x in a)); print(*a)

# ---------- 运行时洗牌端口（packages/shared choice_shuffle.dart） ----------
M = 0xffffffff
def fnv(s):
    h = 0x811c9dc5
    for ch in s.encode('utf-16-le')[::2] if False else [ord(c) for c in s]:
        h ^= ch; h = (h * 0x01000193) & M
    return h
def shuffle_order(qid, n):
    if n < 2 or n > 6: return list(range(n))
    state = fnv(qid) & M
    def nxt():
        nonlocal state
        state = (state + 0x9e3779b9) & M
        z = state
        z = ((z ^ (z >> 16)) * 0x85ebca6b) & M
        z = ((z ^ (z >> 13)) * 0xc2b2ae35) & M
        return (z ^ (z >> 16)) & M
    sh = list(range(n))
    for i in range(n - 1, 0, -1):
        j = nxt() % (i + 1)
        sh[i], sh[j] = sh[j], sh[i]
    return sh
def new_idx(qid, n, ans):
    o = shuffle_order(qid, n)
    return o.index(ans)

findings = []   # (id, 类型, 描述)
def F(i, kind, msg): findings.append((i, kind, msg)); P('  !!', i, kind, msg)

counts = collections.OrderedDict()
posdata = collections.defaultdict(collections.Counter)   # 文件组 -> 数据中答案位置
posrun = collections.defaultdict(collections.Counter)    # 文件组 -> 运行时洗牌后位置
allstems = collections.defaultdict(list)

# ================= 1. chinese-unit5..8.json =================
P('=== 1 chinese-unit5..8.json ===')
for u in range(5, 9):
    d = J(A + 'chinese-unit%d.json' % u)
    ls = UNIT_L[u]
    pairs = d['stepA_match']['pairs']; cc = d['stepB_cardplay']; fall = d['stepC_falling']
    n_a = len(pairs); n_b = 1 + len(cc['hand']); n_c = len(fall['targets']) + len(fall['distractors'])
    n_cg = sum(len(g['targets']) + len(g['distractors']) for g in fall['lessonGroups'])
    sf = d['stepSentenceFill']['questions']; tr = d['stepTransfer']['questions']; rd = d['stepD_reading']['questions']
    counts['unit%d' % u] = dict(A=n_a, B=n_b, C=n_c, Cgroups=n_cg, sf=len(sf), tr=len(tr), rd=len(rd))
    # A: 字音
    seen = set()
    for p in pairs:
        c, py, L = p['char'], p['pinyin'], p['lesson']
        if p['id'] in seen: F('u%d.A.%s' % (u, p['id']), '重复id', '')
        seen.add(p['id'])
        if c not in REC[L] and c not in WRI.get(L, ''): F('u%d.A.%s' % (u, p['id']), '不在本课表', c + ' L%d' % L)
        if c in PY and py not in PY[c]: F('u%d.A.%s' % (u, p['id']), '字音', '%s 数据=%s 参考=%s' % (c, py, '/'.join(PY[c])))
    # B: 偏旁牌（字音+偏旁与字卡对照在 learn 段）
    for h in [cc['start']] + cc['hand']:
        c = h['char']
        if c not in REC[h['lesson']] and c not in WRI.get(h['lesson'], ''): F('u%d.B.%s' % (u, h['id']), '不在本课表', c)
        if 'pinyin' not in h or not h['pinyin']: F('u%d.B.%s' % (u, h['id']), '缺拼音', c)
        elif c in PY and h['pinyin'] not in PY[c]: F('u%d.B.%s' % (u, h['id']), '字音', '%s %s' % (c, h['pinyin']))
    # C: 找字
    for t in fall['targets'] + fall['distractors']:
        c = t['char']
        if c not in REC[t['lesson']] and c not in WRI.get(t['lesson'], ''): F('u%d.C.%s' % (u, t['id']), '不在本课表', c)
    if fall['question'].startswith('选出本课'):
        Lq = fall['targets'][0]['lesson']
        for t in fall['targets']:
            if t['char'] not in REC[Lq]: F('u%d.C.%s' % (u, t['id']), '找字目标不是识字表字(题干要求「生字表里的字」)', '%s 仅在写字表' % t['char'] if t['char'] in WRI.get(Lq, '') else t['char'])
        for t in fall['distractors']:
            if t['char'] in WRI.get(Lq, '') or t['char'] in REC.get(Lq, ''): F('u%d.C.%s' % (u, t['id']), '找字干扰项其实属目标同课(写字表)', '%s L%d' % (t['char'], Lq))
    rad = collections.defaultdict(set)
    for t in fall['targets']: rad[t['char']].add(t['radical'])
    tr_rad = {t['radical'] for t in fall['targets']}
    for t in fall['distractors']:
        if t['radical'] in tr_rad: F('u%d.C.%s' % (u, t['id']), '干扰项与目标偏旁相同', t['char'] + t['radical'])
    for g in fall['lessonGroups']:
        L = g['lesson']
        for t in g['targets']:
            if t['char'] not in REC[L]: F('u%d.C.g%d.%s' % (u, L, t['id']), '目标字不在本课识字表', t['char'])
        for t in g['distractors']:
            if t['char'] in REC[L]: F('u%d.C.g%d.%s' % (u, L, t['id']), '干扰字其实是本课识字', t['char'])
            if t['char'] not in ''.join(REC[x] for x in ls if x != L): F('u%d.C.g%d.%s' % (u, L, t['id']), '他课字不在本单元他课识字表', t['char'])
    # sentence fill / transfer
    for blk, qs in (('sf', sf), ('tr', tr)):
        ids = set()
        for q in qs:
            qid = 'u%d.%s' % (u, q['id'])
            if q['id'] in ids: F(qid, '重复id', '')
            ids.add(q['id'])
            opts = q['options']; a = q['answerIndex']
            if len(set(opts)) != len(opts): F(qid, '选项重复', str(opts))
            if not (0 <= a < len(opts)): F(qid, '答案不在选项内', ''); continue
            ans = opts[a]
            if q['sentence'].count('___') != 1: F(qid, '空位数≠1', q['sentence'])
            posdata['unit%d.%s' % (u, blk)][a] += 1
            posrun['unit%d.%s' % (u, blk)][new_idx(q['id'], len(opts), a)] += 1
            L = q['lesson']
            if L not in ls: F(qid, '课号不在本单元', str(L))
            # 答案落在本课表？
            if len(ans) == 1:
                if ans not in REC[L] and ans not in WRI.get(L, ''): F(qid, '答案字不在本课识字/写字表', '%s L%d' % (ans, L))
            else:
                if ans not in WORDS.get(L, []):
                    F(qid, '答案词不在本课词语表', '%s L%d' % (ans, L))
            # 多字选项（词）不在整册词语表 -> 干扰项超纲词候选
            allw = {w for v in WORDS.values() for w in v}
            for o in opts:
                if len(o) > 1 and o not in allw: allstems['offlist_words'].append((qid, o))
            # 干扰项里的字是否全在整本表/常用字
            for o in opts:
                for ch in o:
                    if ch not in BOOK_ALL and ch not in COMMON and re.match(r'[\u4e00-\u9fff]', ch):
                        allstems['scope_chars'].append((qid, ch, o))
            # 补全后句子
            full = q['sentence'].replace('___', ans)
            allstems['stem:' + re.sub(r'[^\u4e00-\u9fff]', '', q['sentence'])].append(qid)
    # 阅读
    ids = set()
    for q in rd:
        qid = 'u%d.%s' % (u, q['id'])
        opts = q['options']; a = q['answerIndex']
        if len(set(opts)) != len(opts): F(qid, '选项重复', '')
        posdata['unit%d.rd' % u][a] += 1
        posrun['unit%d.rd' % u][new_idx('u%d-%s' % (u, q['id']), len(opts), a)] += 1

P(json.dumps(counts, ensure_ascii=False))

# 重复题（同一去标点题干）
for k, v in allstems.items():
    if k.startswith('stem:') and len(v) > 1: F(','.join(v), '题干重复', k[5:])

# ================= 2. wordchain =================
P('=== 2 wordchain ===')
wc_n = 0
sigs = collections.defaultdict(list)
for u in range(5, 9):
    d = J(A + 'chinese-unit%d-wordchain-items.json' % u)
    dd = J(ROOT + '/docs/data/chinese-g3a-unit%d-wordchain-items.json' % u)
    if d != dd: P('  (docs/data 副本与 assets 不同)', u)
    for it in d['items']:
        wc_n += 1
        key = it['params']['chain']['startKey']
        opts = [o['text'] for o in it['options']]
        idx = it['answer']['indexes']
        for i, o in enumerate(opts):
            has = key in o
            if has != (i in idx): F(it['id'], '接龙答案与规则不符', '%s 选项%s 含key=%s 标答=%s' % (key, o, has, i in idx))
        L = it['params']['lesson']
        sw = it['params']['chain']['startWord']
        for w in [sw] + [opts[i] for i in idx]:
            wl = [x for ll in WORDS.values() for x in ll]
            if w not in wl: F(it['id'], '词不在词语表', w)
        # 词所在课与 lesson 标注
        def wl_lesson(w):
            return [k for k, v in WORDS.items() if w in v]
        for w in [sw] + [opts[i] for i in idx]:
            if L not in wl_lesson(w): F(it['id'], '课号标注与词所在课不符', '%s 标L%d 实在L%s' % (w, L, wl_lesson(w)))
        if '都含有' in it['explanation']['text'] and len(idx) == 1: F(it['id'], '解析措辞', '单个词却写「都含有」：' + it['explanation']['text'])
        sigs[(sw, key, tuple(sorted(opts[i] for i in idx)))].append(it['id'])
        posdata['wordchain'][idx[0]] += 1
for k, v in sigs.items():
    if len(v) > 1: F(','.join(v), '接龙题重复', str(k))
counts['wordchain'] = wc_n

# ================= 3. learn =================
P('=== 3 learn ===')
lc = collections.Counter()
for u in range(5, 9):
    d = J(A + 'chinese-learn-unit%d.json' % u)
    for L in d['lessons']:
        n = L['lesson']; lid = 'learn.L%d' % n
        cards = L['charCards']
        # 小检查
        for s in L['screens']:
            if s['type'] == 'check':
                lc['check'] += 1
                m = re.search(r'「(.)」', s['text'])
                ch = m.group(1); opts = s['options']; a = s['answerIndex']
                if opts[a] not in PY.get(ch, [opts[a]]): F(lid + '.check', '小检查答案读音', '%s 标答 %s 参考 %s' % (ch, opts[a], PY[ch]))
                posdata['learn.check'][a] += 1
                posrun['learn.check'][new_idx(s['text'], len(opts), a)] += 1
                if cards.get(ch, {}).get('pinyin') != opts[a]: F(lid + '.check', '小检查与字卡读音不一致', ch)
        # 字卡
        covered = set(REC.get(n, '')) | set(WRI.get(n, ''))
        for ch in covered:
            if ch not in cards: F(lid, '字卡缺字', ch + (' (识字)' if ch in REC.get(n, '') else ' (写字)'))
        for ch, v in cards.items():
            lc['card'] += 1
            if ch not in covered and not (n == 25 and ch in '大担') and not (n == 26 and ch in '还禁'): F(lid + '.' + ch, '字卡字不在本课表', ch)
            py = v['pinyin']
            if ch in PY and py not in PY[ch]: F(lid + '.' + ch, '字卡读音', '%s 数据=%s 参考=%s' % (ch, py, '/'.join(PY[ch])))
            if v.get('strokes') and len(v.get('strokes', [])) != v['strokeCount']: F(lid + '.' + ch, '笔画数≠笔顺数据条数', '%s strokeCount=%s strokes=%d' % (ch, v['strokeCount'], len(v.get('strokes', []))))
            for w in v.get('words', []):
                if ch not in w: F(lid + '.' + ch, '组词不含本字', w)
        # writeChars
        wc = ''.join(L.get('writeChars', []))
        if sorted(wc) != sorted(WRI.get(n, '')): F(lid, 'writeChars 与写字表不一致', '数据=%s 教材=%s' % (wc, WRI.get(n, '')))
        # 字屏里的 chars 在本课表
        for s in L['screens']:
            for ch in s.get('chars', []):
                if s['type'] == 'char' and ch not in covered and ch not in cards: F(lid, '字屏字不在本课表', ch)
        # 词语卡里的词
        for s in L['screens']:
            if s['type'] == 'word':
                m = re.search(r'：(.+?)。', s['text'])
                if m:
                    ws = m.group(1).split('、')
                    allw = WORDS.get(n, [])
                    extra = [w for w in ws if w not in allw]
                    if '教材词语表' in s['text'] and extra: F(lid + '.word', '标「教材词语表」但含表外词', str(extra))
                    if '教材词语表' not in s['text'] and n in WORDS: pass
                    if '教材词语表' not in s['text'] and n not in WORDS: F(lid + '.word', '本课教材无词语表，词语卡词为产品自拟', '、'.join(ws))
                    miss = [w for w in allw if w not in ws and '教材词语表' in s['text']]
                    if miss: F(lid + '.word', '词语卡漏教材词', str(miss))
        # hint 里「X可以组成「Y」」
        for s in L['screens']:
            if s.get('hint'):
                for m in re.finditer(r'(.)可以组成「(.+?)」', s['hint']):
                    if m.group(1) not in m.group(2): F(lid, 'hint组词不含本字', m.group(0))
    P(' learn unit', u, 'ok')
counts['learn'] = dict(lc)

# ================= 4. textbook-point / garden / after-class / spot =================
P('=== 4 textbook-point / garden / after-class / spot ===')
tp = J(A + 'chinese-g3a-textbook-point-items.json')
ntp = 0
for g in tp['groups']:
    if g['unit'] < 5: continue
    for it in g['items']:
        ntp += 1
        if 'pairs' in it:
            for c, py in it['pairs']:
                if len(c) == 1 and re.match(r'[\u4e00-\u9fff]', c) and re.match(r'^[a-zāáǎàēéěèīíǐìōóǒòūúǔùǖ·]+$', py):
                    if py not in PY.get(c, [py]): F(it['id'], '连线读音', '%s %s 参考 %s' % (c, py, PY[c]))
                    L = int(re.search(r'l(\d+)', g['id']).group(1)) if 'l' in g['id'] and re.search(r'-l(\d+)', g['id']) else None
                    if L and c not in REC.get(L, '') and c not in WRI.get(L, ''): F(it['id'], '连线字不在本课表', '%s L%d' % (c, L))
        else:
            o = it['options']; a = it['answer']
            if a not in o: F(it['id'], '答案不在选项内', '')
            if len(set(o)) != len(o): F(it['id'], '选项重复', '')
            posdata['tp.choice'][o.index(a)] += 1
d_ids = collections.Counter(i['id'] for g in tp['groups'] for i in g['items'])
for k, v in d_ids.items():
    if v > 1: F(k, '题号重复', '')
counts['textbook-point(u5-8)'] = ntp
ngd = 0
for u in range(5, 9):
    d = J(A + 'chinese-garden-unit%d.json' % u)
    for g in d['groups']:
        for it in g['items']:
            ngd += 1
            o = it['options']; a = it['answer']
            if a not in o: F(it['id'], '答案不在选项内', '')
            posdata['garden'][o.index(a)] += 1
counts['garden-unit5-8'] = ngd
ac = J(A + 'chinese-g3a-after-class-items.json')
nac = 0
for L in ac['lessons']:
    if L['lesson'] < 14: continue
    for it in L['items']:
        nac += 1
        o = it['options']; a = it['answer']
        if a not in o: F(it['id'], '答案不在选项内', '')
        if len(set(o)) != len(o): F(it['id'], '选项重复', '')
        posdata['after-class'][o.index(a)] += 1
        # 最长项即答案？
        if len(a) == max(len(x) for x in o) and len(o) > 1 and sum(1 for x in o if len(x) == len(a)) == 1: posdata['after-class.longest'][1] += 1
        else: posdata['after-class.longest'][0] += 1
counts['after-class(14-26)'] = nac
sp = J(A + 'chinese-g3a-spot-items.json')
nsp = 0
for u in sp['units']:
    if u['unit'] < 5: continue
    for it in u['items']:
        nsp += 1
        for e in it['errors']:
            at = e['at']; t = it['text']
            # at 的含义：核对是否指向错字（0 起字符下标 / 按字节？）
            hit = [i for i, ch in enumerate(t) if ch == e['wrong']]
            if at not in hit:
                F(it['id'], 'spot.at 不指向错字', 'at=%d 错字「%s」出现于下标 %s；文本=%s' % (at, e['wrong'], hit, t))
            if e['right'] not in e['options'] or e['wrong'] not in e['options']: F(it['id'], 'spot选项缺正误字', str(e))
counts['spot(u5-8)'] = nsp
P(json.dumps(counts, ensure_ascii=False))

# ================= 5. 汇总 =================
P('=== 5 位置分布（数据下标 / 运行时洗牌后下标，0=A） ===')
for k in sorted(posdata):
    P(k, 'data', dict(sorted(posdata[k].items())), 'runtime', dict(sorted(posrun[k].items())) if k in posrun else '-')
P('=== 5b 多字选项不在整册词语表（干扰项/表外词）===')
ow = collections.defaultdict(list)
for qid, o in allstems['offlist_words']: ow[o].append(qid)
for o, v in sorted(ow.items()): P(o, len(v), v[:4])
P('=== 6 选项字不在整本识字/写字表也不在常用字名单（仅列去重字，人工判断超纲） ===')
sc = collections.defaultdict(list)
for qid, ch, o in allstems['scope_chars']: sc[ch].append(qid)
P(' '.join('%s(%d)' % (ch, len(v)) for ch, v in sorted(sc.items())))
P('无strokes字卡数：', sum(1 for u in range(5,9) for L in J(A+'chinese-learn-unit%d.json'%u)['lessons'] for v in L['charCards'].values() if not v.get('strokes')))
if '--dump' in sys.argv:
    for ch, v in sorted(sc.items()): P(ch, v[:6])
P('总计发现项', len(findings))
