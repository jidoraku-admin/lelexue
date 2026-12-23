#!/usr/bin/env python3
"""CH-95：给听写缺卡的写字表字补字卡（无笔顺、无读音，待 CH-93-b/c 补），并把本课写字表字全部并入 writeChars。
文本插入，不重排 JSON；自动识别各单元文件的缩进。用法：python3 apps/chinese/tool/add_char_cards.py
"""
import json
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
LEARN = os.path.join(ROOT, 'apps', 'chinese', 'assets', 'tongbian', 'g3a')
GRID = json.load(open(os.path.join(ROOT, 'docs', 'data', 'chinese-g3a-write-chars.json'), encoding='utf-8'))['lessons']

# 课 -> 单元
UNIT_OF = {15: 5, 16: 6, 17: 6}  # 第 1–2、4–6、8、11、12、14 课已在 PR #5198、#5206、#5222、#5234 补过，不再重跑

# 第 8 课写字表里恒圣萌妥轴阁培厘 8 字按位置归第 8 课，但教材第 8 课写字只到「晒」，疑属园地识字，归属核实前不补卡（lesson_kp_map_test 的 cardNotInTextbook 会拦）
DEFER = set('恒圣萌妥轴阁培厘申介绍宗旨占乏')  # 申介绍宗旨占乏按位置归第 12 课，但不在教材第 12 课，疑属园地，同样暂缓

# 字: (拼音, 部首, 部首名, 笔画数, 结构, 释义, 组词)
CARDS = {
    15: {
        '盛': ('shèng', '皿', '皿字底', 11, '上下', '兴旺；丰富', ['盛开', '茂盛']),
        '耍': ('shuǎ', '而', '而字旁', 9, '上下', '玩；戏弄', ['玩耍', '耍赖']),
        '使': ('shǐ', '亻', '单人旁', 8, '左右', '用；让', ['使用', '使劲']),
        '欠': ('qiàn', '欠', '欠字旁', 4, '独体', '缺少；不够', ['欠债', '欠缺']),
        '朝': ('cháo', '月', '月字旁', 12, '左右', '面对；向着', ['朝着', '朝阳']),
    },
    16: {
        '景': ('jǐng', '日', '日字头', 12, '上下', '风景；情形', ['风景', '景色']),
        '淡': ('dàn', '氵', '三点水', 11, '左右', '不浓；颜色浅', ['淡水', '浅淡']),
        '浅': ('qiǎn', '氵', '三点水', 8, '左右', '从上到下距离小', ['浅水', '深浅']),
        '底': ('dǐ', '广', '广字旁', 8, '半包围', '最下面的部分', ['水底', '底下']),
        '岩': ('yán', '山', '山字头', 8, '上下', '岩石', ['岩石', '岩洞']),
        '鹿': ('lù', '鹿', '鹿字旁', 11, '半包围', '一种善跑的动物', ['小鹿', '梅花鹿']),
        '划': ('huá', '刂', '立刀旁', 6, '左右', '用桨拨水前进', ['划船', '划水']),
        '布': ('bù', '巾', '巾字旁', 5, '上下', '用棉麻等织成的材料', ['布料', '瀑布']),
        '茂': ('mào', '艹', '草字头', 8, '上下', '草木旺盛', ['茂盛', '茂密']),
        '密': ('mì', '宀', '宝盖头', 11, '上下', '距离近；空隙小', ['茂密', '密林']),
        '料': ('liào', '斗', '斗字旁', 10, '左右', '材料', ['材料', '布料']),
    },
    17: {
        '灰': ('huī', '火', '火字旁', 6, '半包围', '像木柴烧完后的颜色', ['灰色', '灰尘']),
        '跟': ('gēn', '足', '足字旁', 13, '左右', '在后面紧接着；和', ['跟着', '跟随']),
        '壳': ('qiào', '士', '士字头', 7, '上下', '坚硬的外皮', ['地壳', '甲壳']),
        '院': ('yuàn', '阝', '左耳旁', 9, '左右', '房屋围着的空地', ['院子', '庭院']),
        '透': ('tòu', '辶', '走之旁', 10, '半包围', '穿过；明显', ['透明', '透过']),
        '除': ('chú', '阝', '左耳旁', 9, '左右', '去掉', ['除去', '除了']),
        '踩': ('cǎi', '足', '足字旁', 15, '左右', '脚底接触物体并用力', ['踩踏', '踩水']),
    },
}


def q(s):
    return json.dumps(s, ensure_ascii=False)


def card_blocks(items, pad, sp):
    i = pad + sp
    blocks = []
    for ch, (p, r, rn, n, st, m, ws) in items:
        blocks.append([
            pad + q(ch) + ': {',
            i + '"pinyin": %s,' % q(p), i + '"radical": %s,' % q(r), i + '"radicalName": %s,' % q(rn),
            i + '"strokeCount": %d,' % n, i + '"structure": %s,' % q(st), i + '"meaning": %s,' % q(m),
            i + '"words": [',
            i + sp + (',\n' + i + sp).join(q(w) for w in ws),
            i + ']',
            pad + '}',
        ])
    for b in blocks[:-1]:
        b[-1] = pad + '},'
    return [ln for b in blocks for ln in b]


def main():
    for unit in sorted(set(UNIT_OF[l] for l in CARDS)):
        path = os.path.join(LEARN, 'chinese-learn-unit%d.json' % unit)
        lines = open(path, encoding='utf-8').read().split('\n')
        for lesson in sorted((l for l in CARDS if UNIT_OF[l] == unit), reverse=True):
            i = next(n for n, s in enumerate(lines) if s.strip() == '"lessonId": "u%d-l%d",' % (unit, lesson))
            ind = lines[i][:len(lines[i]) - len(lines[i].lstrip())]
            cc = next(n for n in range(i, len(lines)) if lines[n] == ind + '"charCards": {')
            step = len(lines[cc + 1]) - len(lines[cc + 1].lstrip()) - len(ind)
            sp = ' ' * step
            end = next(n for n in range(cc, len(lines)) if lines[n] == ind + '},')
            assert lines[end + 1] == ind + '"writeChars": ['
            we = next(n for n in range(end, len(lines)) if lines[n] == ind + ']')
            write = [c for c in GRID[str(lesson)]['writeChars'] if c not in DEFER]
            lines[end + 1:we] = [ind + '"writeChars": ['] + [
                ind + sp + '"%s"%s' % (c, ',' if k < len(write) - 1 else '') for k, c in enumerate(write)]
            assert lines[end - 1] == ind + sp + '}'
            lines[end - 1] = ind + sp + '},'
            lines[end:end] = card_blocks(list(CARDS[lesson].items()), ind + sp, sp)
        with open(path, 'w', encoding='utf-8') as f:
            f.write('\n'.join(lines))


if __name__ == '__main__':
    main()
