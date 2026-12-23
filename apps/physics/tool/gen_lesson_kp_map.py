#!/usr/bin/env python3
"""PH-IN-45：生成 docs/data/physics-g8a-lesson-kp-map.json。

输入：docs/planning/textbook-alignment/physics.md §一 的教材知识点表（只含页码、知识点名称）、
      apps/physics/assets/pep/g8a 的学页与题库。
规则：每个教材知识点按 SPEC 里的关键词到本课学页文字、本章题目文字里找证据；
      主线点要「学页至少一处 + 题至少两道」才算 covered，否则列入 gaps 并写补行；
      拓展点只记录，不做门槛。
用法：python3 apps/physics/tool/gen_lesson_kp_map.py [--check]
"""
import glob
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
DOC = ROOT / 'docs/planning/textbook-alignment/physics.md'
OUT = ROOT / 'docs/data/physics-g8a-lesson-kp-map.json'
BASE = ROOT / 'apps/physics/assets/pep/g8a'
CH = {'一': 1, '二': 2, '三': 3, '四': 4, '五': 5, '六': 6}
PDF_OFFSET = 7

# (章, 节) -> {行序号: (学页关键词, 题关键词)}；只写「产品 ✓ 的主线点」，其余行不检索。
S = {}
S[(1, 1)] = {2: ('零刻线|量程|分度值', '零刻线|量程|分度值'), 3: ('紧靠|视线|单位', '紧靠|视线|正对|单位')}
S[(1, 2)] = {0: ('位置随时间|运动', '机械运动|在运动|位置'), 1: ('参照物', '参照物'),
             2: ('参照物不同', '参照物.*(不同|不一定)|以.*为参照物'), 3: ('相对', '相对|静止')}
S[(1, 3)] = {0: ('比快慢', '谁.*快|比较.*快慢|相同时间|相同路程'), 1: ('v = s|速度', 'v = s|速度.*(多少|是)'),
             2: ('单位|千克', 'm/s|km/h'), 4: ('匀速', '匀速'), 5: ('变速|匀速', '变速'),
             6: ('平均速度', '平均速度'), 7: ('v = s|速度', '路程.*时间|速度是多少|求.*速度')}
S[(1, 4)] = {0: ('路程 s 和时间|测速度', '平均速度|测.*(路程|时间)'), 2: ('停表|路程用刻度尺|坡度', '斜面|小车'),
             3: ('平均速度|坡度', '下半段|后半段|斜面')}
S[(2, 1)] = {0: ('振动产生', '振动'), 2: ('介质传播|真空', '真空|介质'), 3: ('固体、液体、气体', '固体|液体|气体'),
             5: ('介质', '声速|340|传播速度'), 6: ('回声', '回声')}
S[(2, 2)] = {0: ('频率决定音调', '音调|频率'), 1: ('频率', '频率|赫兹|Hz'), 2: ('频率', '波形|疏密|密'),
             3: ('超声和次声', '20|听觉|超声|次声'), 5: ('振幅', '响度|振幅'), 7: ('音色', '音色')}
S[(2, 3)] = {1: ('回声定位', '蝙蝠|回声定位|倒车'), 2: ('声呐|测深', '声呐|海'), 3: ('检查|超声可用', 'B 超|听诊|检查'),
             5: ('能量', '能量|烛焰'), 6: ('清洗|超声可用', '清洗|碎石'), 7: ('一半', '回声.*(距离|多远)|单程|往返')}
S[(2, 4)] = {0: ('噪声', '噪声'), 2: ('分贝', '分贝|dB'), 5: ('三条途径', '途径|声源处|接收处'),
             6: ('耳塞|挡住|不让', '耳罩|消声|隔音|禁鸣|耳塞')}
S[(2, 5)] = {0: ('目标|选材料', '隔音'), 1: ('途径|选材料', '隔音|材料'), 2: ('对比', '对比|前后'),
             3: ('空间占用率|安全环保', '空间占用|易得|安全环保|隔音性能')}
S[(3, 1)] = {0: ('冷热程度', '冷热'), 1: ('热胀冷缩', '热胀冷缩'), 2: ('0 摄氏度|100 摄氏度', '0 ℃|100 ℃|冰水混合'),
             3: ('先看|量程|分度值', '分度值|量程'), 4: ('温度计', '玻璃泡|示数稳定|视线')}
S[(3, 2)] = {0: ('固态|熔化', '固态|液态|气态|物态'), 1: ('熔化', '熔化|凝固'), 2: ('熔点|熔化', '海波|石蜡'),
             3: ('晶体', '晶体|熔点'), 4: ('晶体', '凝固点'), 6: ('吸热', '吸热|放热')}
S[(3, 3)] = {0: ('汽化|液化', '汽化|液化'), 1: ('沸腾', '沸腾'), 2: ('沸腾时温度', '沸腾.*温度|温度.*沸腾'),
             3: ('沸腾', '沸点|100 ℃'), 5: ('持续吸热', '持续|继续加热|吸热'), 10: ('液化', '白气|露珠|起雾|液化'),
             12: ('液化', '烫伤|液化.*放热')}
S[(3, 4)] = {0: ('升华|凝华', '升华|凝华'), 1: ('升华', '樟脑|升华'), 2: ('凝华', '霜|雾凇|冰花|凝华'),
             3: ('吸热', '干冰|吸热|放热'), 4: ('三态', '三态|固态|液态'), 5: ('云、雨', '云|雨|雪|水循环')}
S[(3, 5)] = {0: ('变化前后', '厨房|锅|蒸'), 1: ('厨房|改进', '小火|沸腾'), 3: ('改进', '改进|建议')}
S[(4, 1)] = {1: ('直线传播', '直线传播|沿直线'), 2: ('光', '光线'), 4: ('影子', '影子|影'), 5: ('小孔', '小孔')}
S[(4, 2)] = {1: ('同一平面', '纸板|反射定律'), 2: ('反射', '法线|入射角|反射角'), 3: ('反射角等于入射角', '反射角'),
             4: ('可逆', '可逆'), 5: ('漫反射', '漫反射|镜面反射')}
S[(4, 3)] = {0: ('像', '玻璃板|蜡烛|平面镜'), 1: ('像与物|对称', '等大|大小|距离|对称'), 2: ('虚像', '虚像')}
S[(4, 4)] = {0: ('折射', '折射'), 1: ('折射', '折射角|法线'), 2: ('斜射|方向改变', '偏折|折射角'),
             3: ('垂直入射', '垂直'), 4: ('可逆', '可逆'), 5: ('变浅', '变浅|叉鱼|鱼')}
S[(4, 5)] = {0: ('七色|三棱镜', '色散|三棱镜|七色|彩虹'), 1: ('白光', '白光|彩虹'), 2: ('三原色', '三原色|红、绿、蓝')}
S[(5, 1)] = {0: ('中间厚|中间薄', '凸透镜|凹透镜'), 2: ('会聚|发散', '会聚|发散'), 4: ('焦', '焦点|焦距')}
S[(5, 2)] = {0: ('照相机', '照相机'), 1: ('投影仪', '投影仪'), 2: ('放大镜', '放大镜'), 3: ('实像|虚像', '实像|虚像')}
S[(5, 3)] = {0: ('物距', '物距'), 1: ('物距', '光具座|物距'), 2: ('二倍焦距', '二倍焦距|2f|倒立'), 3: ('物距', '像距|物距')}
S[(5, 4)] = {0: ('晶状体', '晶状体|视网膜'), 3: ('近视', '近视'), 4: ('远视', '远视')}
S[(5, 5)] = {0: ('物镜|目镜', '物镜|目镜|望远镜'), 3: ('选择|物镜', '焦距|镜筒|望远镜'), 4: ('望远镜', '望远镜|制作')}
S[(6, 1)] = {0: ('物质的多少|千克', '质量'), 1: ('质量', '形状|位置|状态|不变'), 5: ('天平', '天平|游码|砝码')}
S[(6, 2)] = {0: ('密度', 'm-V|图像|质量.*体积'), 1: ('ρ = m', '密度'), 2: ('单位', 'kg/m³|g/cm³'),
             3: ('密度', '密度表|查'), 4: ('ρ = m', '密度.*(多少|是)|求.*密度'), 5: ('同种物质|不同物质', '同种|不同物质|一定')}
S[(6, 3)] = {0: ('视线|量筒', '量筒|mL'), 1: ('天平测质量|量筒测体积', '盐水|量筒'), 2: ('水面差值', '不规则|水面|排'),
             3: ('天平测质量|量筒测体积', '石块|小石')}
S[(6, 4)] = {0: ('m = ρV', '质量.*(多少|是)|求质量|m = ρV'), 1: ('V = m', '体积.*(多少|是)|求体积'),
             2: ('鉴别', '鉴别|是不是|纯')}


# PH-IN-59：补全此前未写检索词的 27 个主线点与 43 个拓展点（0085/0087 口径：不再信 SPEC 表里的「产品 ✓」自填列）。
# 键 (章, 节, 行序号)；主线点要求「学至少一处 + 题至少两道」，拓展点「学至少一张卡 + 题至少一道」。
X = {
    (1, 1, 0): ('标准量|物理量', '标准量|物理量'), (1, 1, 1): ('μm|nm', 'μm|nm|换算|mm'),
    (1, 1, 4): ('估测|身体', '估测|估计|拃|步'), (1, 1, 5): ('1 min = 60|秒表', 'min|h|秒表'),
    (1, 1, 6): ('秒表|日晷', '秒表|停表|日晷|沙漏'), (1, 1, 7): ('误差', '误差'),
    (1, 1, 8): ('国际单位制|国际', '国际单位|国际'),
    (1, 3, 3): ('曲线', '曲线'), (1, 3, 8): ('车程', '车程|行驶|全程'),
    (1, 4, 1): ('区间测速', '区间测速|测速'), (1, 4, 4): ('传感器|超声', '传感器|超声'),
    (2, 1, 1): ('记录|唱片|磁带', '唱片|磁带|录音|存储'), (2, 1, 4): ('声波', '声波'),
    (2, 1, 7): ('骨传导', '骨传导'), (2, 2, 4): ('猫|狗', '猫|狗|动物'),
    (2, 2, 6): ('远近|距离', '远近|距离.*响度|响度.*距离'), (2, 2, 8): ('乐音|乐器', '乐音|乐器|琴|鼓|笛'),
    (2, 3, 0): ('次声', '次声'), (2, 3, 4): ('探伤|裂纹', '探伤|裂纹|检测'),
    (2, 3, 8): ('天坛', '天坛|回音壁'), (2, 4, 1): ('波形', '波形'),
    (2, 4, 3): ('90|70|50', '90|70|50|分贝|dB'), (2, 4, 4): ('危害|听力', '危害|听力|伤害'),
    (2, 5, 3): ('评价|空间', '评价|空间|材料.*环保|成本'),
    (3, 1, 5): ('体温计', '体温计'), (3, 1, 6): ('电子体温|测温枪|热电偶', '电子体温|测温枪|热电偶|红外'),
    (3, 1, 7): ('冰箱|冷冻室', '冰箱|冷冻室|冷藏室'),
    (3, 2, 5): ('熔点表|凝固点', '凝固点|酒精温度计|水银'), (3, 2, 7): ('冰饮|菜窖', '菜窖|冰饮|保鲜|冰块'),
    (3, 3, 4): ('沸点', '沸点'), (3, 3, 6): ('着火点|纸锅', '着火点|纸锅'),
    (3, 3, 7): ('蒸发', '蒸发'), (3, 3, 8): ('蒸发.*(吸热|致冷|变凉)|酒精', '蒸发.*(吸热|致冷|变凉)|酒精|出汗'),
    (3, 3, 9): ('两种形式|蒸发.*沸腾', '蒸发.*沸腾|沸腾.*蒸发|汽化'),
    (3, 3, 11): ('压缩体积|降低温度', '压缩|液化石油气|降低温度'),
    (3, 3, 13): ('冰箱|热棒', '冰箱|热棒|青藏'),
    (3, 4, 6): ('节水|水资源', '节水|水资源'), (3, 5, 2): ('烫伤', '烫伤|揭锅盖|蒸汽'),
    (4, 1, 0): ('光源', '光源'), (4, 1, 3): ('激光|三点一线|准直', '激光|三点一线|准直|队列'),
    (4, 1, 6): ('3×10|光速', '光速|3×10|雷|闪电'), (4, 1, 7): ('光年', '光年'),
    (4, 2, 0): ('反射', '看见|反射光'), (4, 2, 6): ('光污染|幕墙', '光污染|幕墙'),
    (4, 3, 3): ('潜望镜|口镜', '潜望镜|口镜'), (4, 3, 4): ('凸面镜|凹面镜|太阳灶', '凸面镜|凹面镜|太阳灶|后视镜'),
    (4, 4, 6): ('海市蜃楼', '海市蜃楼'), (4, 5, 3): ('红外', '红外'), (4, 5, 4): ('紫外', '紫外'),
    (5, 1, 1): ('主光轴|光心', '主光轴|光心'), (5, 1, 3): ('会聚透镜|发散透镜', '会聚透镜|发散透镜|会聚|发散'),
    (5, 1, 5): ('阳光|焦距', '阳光|太阳光.*焦|焦距'), (5, 1, 6): ('冰透镜|引火|取火', '冰透镜|引火|取火|瓶装水|水瓶'),
    (5, 2, 4): ('数码|电荷', '数码|感光|电荷'), (5, 2, 5): ('自制|模型照相机', '自制|模型|暗箱'),
    (5, 4, 1): ('睫状体', '睫状体|调节'), (5, 4, 2): ('明视|近点|远点', '明视|近点|远点|25 cm'),
    (5, 4, 5): ('度数|焦度', '度数|焦度'), (5, 4, 6): ('爱眼|预防', '爱眼|预防|用眼|眼保健'),
    (5, 5, 1): ('视角', '视角'), (5, 5, 2): ('放大倍率|倍', '放大倍率|倍率|焦距之比'), (5, 5, 5): ('宇宙', '宇宙|天文'),
    (6, 1, 2): ('数量级|质量', '数量级|约为|大约'), (6, 1, 3): ('台秤|案秤|电子秤', '台秤|案秤|电子秤'),
    (6, 1, 4): ('镊子|不超', '镊子|不超|称量|潮湿|腐蚀'), (6, 1, 6): ('电子天平|粉末|液体', '电子天平|粉末|烧杯'),
    (6, 1, 7): ('千克', '千克的由来|原器|标准'), (6, 2, 6): ('4 ℃|4℃|温度', '4 ℃|4℃|冻裂|水管'),
    (6, 3, 4): ('瑞利|氩', '瑞利|氩'), (6, 4, 3): ('选材|泡沫|碳纤维', '选材|泡沫|碳纤维|材料'),
    (6, 4, 4): ('材料|社会', '材料|社会|合金|纳米'),
}

# 补行：第一、二章 PH-IN-49，第三至六章 PH-IN-50；超纲项移出行见 OUT_OF_SCOPE。
def fix_row(ch):
    return 'PH-IN-49' if ch <= 2 else 'PH-IN-50'


def parse_points():
    t = DOC.read_text()
    a = t.index('## 一 教材知识点清单')
    b = t.index('## 二 产品内容清单')
    rows, cur, i = [], None, 0
    for ln in t[a:b].splitlines():
        m = re.match(r'### 第(.)章 第(\d)节 (.+?)（p\.(\d+)–(\d+)', ln)
        if m:
            cur = {'ch': CH[m.group(1)], 'sec': int(m.group(2)), 'title': m.group(3),
                   'p0': int(m.group(4)), 'p1': int(m.group(5))}
            i = 0
            continue
        if cur and ln.startswith('| ') and not ln.startswith('| 知识点') and not ln.startswith('|---'):
            c = [x.strip() for x in ln.strip('|').split('|')]
            rows.append({**cur, 'idx': i, 'name': c[0], 'pages': c[1], 'cls': c[2], 'prod': c[3]})
            i += 1
    return rows


def norm_pages(p):
    return '、'.join(re.findall(r'\d+(?:–\d+)?', p))


def pdf_pages(pages):
    return re.sub(r'\d+', lambda m: str(int(m.group(0)) + PDF_OFFSET), norm_pages(pages))


def learn_data():
    res = {}
    for c in range(1, 7):
        d = json.load(open(BASE / f'learn/ch{c:02d}.json'))
        for k, les in enumerate(d['lessons'], 1):
            res[(c, k)] = les
    return res


STEMS = {}
MANUAL = json.load(open(Path(__file__).with_name('kp_questions.json')))['points']


def _bigrams(t):
    t = re.sub(r'\s+', '', t if isinstance(t, str) else json.dumps(t, ensure_ascii=False))
    return {t[i:i + 2] for i in range(len(t) - 1)}


def _dice(a, b):
    return 2 * len(a & b) / (len(a) + len(b)) if a and b else 0.0


def dedupe_ids(ids):
    """PH-IN-60 ④：题表去重。同 id 只留一次；题干 Dice ≥ 0.75 的近重复只算一道（留先出现的）。"""
    out, grams = [], []
    for qid in ids:
        if qid in out:
            continue
        g = _bigrams(STEMS[qid])
        if any(_dice(g, h) >= 0.75 for h in grams):
            continue
        out.append(qid)
        grams.append(g)
    return out


def q_corpus():
    qs = []  # (chapter, id, text)
    for f in sorted(glob.glob(str(BASE / 'data/*.json'))):
        name = Path(f).name
        m = re.match(r'ch0(\d)', name)
        if not m:
            continue
        ch = int(m.group(1))
        try:
            d = json.load(open(f))
        except Exception:
            continue
        if isinstance(d, dict) and 'questions' in d and 'bank' not in d and 'items' not in d:
            for n, q in enumerate(d['questions']):
                # 题号 1-based（ch0X-application#N）= questions 列表 0-based 下标 N-1，与测试同口径。
                qid = f"{d['id']}#{n + 1}"
                STEMS[qid] = q.get('prompt') or q.get('stem') or json.dumps(q, ensure_ascii=False)
                qs.append((ch, qid, json.dumps(q, ensure_ascii=False)))
        elif isinstance(d, dict) and 'items' in d:
            for q in d['items']:
                if 'stem' in q:
                    if q['id'] in STEMS:  # PH-IN-66：同名 id 不再静默覆盖，直接报错
                        raise SystemExit('题 id 重复：%s（%s）' % (q['id'], name))
                    STEMS[q['id']] = q['stem']
                    qs.append((ch, q['id'], json.dumps(
                        {'s': q['stem'], 'o': q.get('options'), 'e': q.get('explanation')}, ensure_ascii=False)))
    return qs


def main():
    rows = parse_points()
    learn = learn_data()
    qs = q_corpus()
    secs = {}
    for r in rows:
        secs.setdefault((r['ch'], r['sec']), []).append(r)
    chapters = []
    totals = {'points': 0, 'main': 0, 'ext': 0, 'covered': 0, 'gaps': 0}
    for ch in range(1, 7):
        lessons = []
        for (c, s), rs in sorted(secs.items()):
            if c != ch:
                continue
            les = learn[(c, s)]
            screens = les['screens']
            kps = [x for x in screens if x['type'] == 'keypoints'][0]['keyPoints']
            lesson = {'lesson': s, 'title': rs[0]['title'], 'pages': f"{rs[0]['p0']}–{rs[0]['p1']}",
                      'pdfPages': f"{rs[0]['p0'] + PDF_OFFSET}–{rs[0]['p1'] + PDF_OFFSET}",
                      'learnLessonId': les['lessonId'], 'points': [], 'gaps': [], 'extension': []}
            for r in rs:
                base = {'ref': f"{c}.{s}.{r['idx'] + 1}", 'name': r['name'],
                        'pages': norm_pages(r['pages']), 'pdfPages': pdf_pages(r['pages'])}
                totals['points'] += 1
                ext = r['cls'] == '拓'
                totals['ext' if ext else 'main'] += 1
                spec = X.get((c, s, r['idx'])) or S.get((c, s), {}).get(r['idx'])
                if not spec:
                    lesson['gaps'].append({**base, 'fixRow': 'PH-IN-59', 'reason': '没有检索词'})
                    totals['gaps'] += 1
                    continue
                lre, qre = re.compile(spec[0]), re.compile(spec[1])
                kidx = [i for i, k in enumerate(kps) if lre.search(k)]
                screen_hit = [i for i, sc in enumerate(screens)
                              if sc['type'] in ('card', 'check', 'phenomenon', 'keypoints')
                              and lre.search(json.dumps(sc, ensure_ascii=False))]
                if base['ref'] in MANUAL:
                    # PH-IN-61：人工题表优先，题 id 必须真实存在。
                    missing = [x for x in MANUAL[base['ref']] if x not in STEMS]
                    if missing:
                        raise SystemExit('kp_questions.json 题不存在：%s %s' % (base['ref'], missing))
                    qids = dedupe_ids(MANUAL[base['ref']])
                else:
                    qids = dedupe_ids([qid for (qc, qid, txt) in qs if qc == c and qre.search(txt)])
                need = 1 if ext else 2
                if (kidx or screen_hit) and len(qids) >= need:
                    item = {**base, 'learn': {'lessonId': les['lessonId'], 'keyPoints': kidx,
                                              'screens': screen_hit},
                            'questions': qids[:6], 'questionCount': len(qids)}
                    if ext:
                        item['kind'] = 'extension'
                    lesson['points'].append(item)
                    totals['covered'] += 1
                    totals['covered_ext' if ext else 'covered_main'] = totals.get('covered_ext' if ext else 'covered_main', 0) + 1
                else:
                    why = '学页无对应内容' if not (kidx or screen_hit) else f'题不足 {need} 道（{len(qids)}）'
                    lesson['gaps'].append({**base, 'fixRow': 'PH-IN-59', 'reason': why, 'kind': '拓展' if ext else '主线'})
                    totals['gaps'] += 1
            lessons.append(lesson)
        chapters.append({'chapter': ch, 'lessons': lessons})
    doc = {
        'source': '依据 docs/planning/textbook-alignment/physics.md（0085）；只写页码、知识点名称，不抄教材原文（0003/0012）。',
        'status': 'PH-IN-45、PH-IN-59、PH-IN-61（#4256）。points：逐点实测，主线点至少一处学页加两道直接题，拓展点至少一张学页卡加一道题（0085/0087）；'
                  'gaps：实测不足的点，须由补行补齐；outOfScope：产品有而教材没有，须由移出行删除。'
                  '校验见 apps/physics/test/lesson_kp_map_test.dart；本文件由 apps/physics/tool/gen_lesson_kp_map.py 生成。',
        'pageNote': '页码为教材书内印刷页码；PDF 页 = 书内页 + 7（pdfPages 列同写）。',
        'subject': 'physics', 'grade': 8, 'volume': 1,
        'counts': totals,
        'outOfScope': OUT_OF_SCOPE,
        'chapters': chapters,
    }
    text = json.dumps(doc, ensure_ascii=False, indent=2) + '\n'
    if '--check' in sys.argv:
        sys.exit(0 if OUT.read_text() == text else 1)
    OUT.write_text(text)
    print(json.dumps(totals, ensure_ascii=False))


# 产品有而教材没有的项（审计 §三 偏差）；removeRow 为负责移出的 WBS 行。
OUT_OF_SCOPE = [
    {'item': '估读到分度值下一位（学页、概念动画、题、游戏、古籍页）', 'lesson': '1.1', 'removeRow': 'PH-IN-46', 'status': '已移出（PR #4923）'},
    {'item': '讲解脚本：分子点阵间距、物体内部结构', 'lesson': '3.2、3.4', 'removeRow': 'PH-IN-47', 'status': '已移出（PR #4936、#4957、#4976、#5033、#5050、#5071）'},
    {'item': '讲解脚本：物体的颜色、青与品红', 'lesson': '4.5', 'removeRow': 'PH-IN-47', 'status': '已移出（PR #4936、#4957、#4976、#5033、#5050、#5071）'},
    {'item': '讲解脚本：天平靠力矩平衡', 'lesson': '6.1', 'removeRow': 'PH-IN-47', 'status': '已移出（PR #4936、#4957、#4976、#5033、#5050、#5071）'},
    {'item': '折射率、更密传播更慢话术', 'lesson': '4.4', 'removeRow': 'PH-IN-47', 'status': '已移出（PR #4936、#4957、#4976、#5033、#5050、#5071）'},
    {'item': '路程-时间图像题 2 题、像相对人的速度 1 题、影高比例场景、水下看岸上的树、温差 2 题', 'lesson': '1.3、4.1、4.3、4.4、3.x', 'removeRow': 'PH-IN-47', 'status': '已移出（PR #4936、#4957、#4976、#5033、#5050、#5071）'},
]

if __name__ == '__main__':
    main()
