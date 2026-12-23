#!/usr/bin/env python3
"""CH-95：给识字表缺卡的字补字卡（只补卡，不动 writeChars；无笔顺，读音待 chinese-char-voice 工作流）。
文本插入，不重排 JSON；自动识别各单元文件的缩进。用法：python3 apps/chinese/tool/add_char_cards.py
"""
import json
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
LEARN = os.path.join(ROOT, 'apps', 'chinese', 'assets', 'tongbian', 'g3a')
GRID = json.load(open(os.path.join(ROOT, 'docs', 'data', 'chinese-g3a-write-chars.json'), encoding='utf-8'))['lessons']

# 课 -> 单元。蓝色多音字（中 大 几 少 角 还 处 强 记 禁 答 应 冲）与读音存疑的「哩」本次不补，待 CH-93 核对。
UNIT_OF = {4: 2, 5: 2, 6: 2, 9: 3, 10: 3, 11: 4, 12: 4, 16: 6, 18: 6, 19: 6, 24: 8}

# 字: (拼音, 部首, 部首名, 笔画数, 结构, 释义, 组词)
CARDS = {
    4: {
        '磨': ('mó', '石', '石字旁', 16, '半包围', '摩擦；折磨', ['磨刀', '磨炼']),
        '萧': ('xiāo', '艹', '草字头', 11, '上下', '冷落；不热闹', ['萧条', '萧瑟']),
        '促': ('cù', '亻', '单人旁', 9, '左右', '急迫；催', ['催促', '促进']),
    },
    5: {'棕': ('zōng', '木', '木字旁', 12, '左右', '棕榈树；像棕毛的颜色', ['棕色', '棕熊'])},
    6: {
        '喇': ('lǎ', '口', '口字旁', 12, '左右', '用于「喇叭」', ['喇叭']),
        '叭': ('bā', '口', '口字旁', 5, '左右', '用于「喇叭」', ['喇叭']),
    },
    9: {
        '倍': ('bèi', '亻', '单人旁', 10, '左右', '加等量；成倍', ['加倍', '倍数']),
        '官': ('guān', '宀', '宝盖头', 8, '上下', '政府中的公职人员', ['官员', '官兵']),
    },
    10: {
        '委': ('wěi', '女', '女字底', 8, '上下', '托付；曲折', ['委屈', '委托']),
        '局': ('jú', '尸', '尸字头', 7, '半包围', '机构；部分', ['邮局', '局面']),
        '搞': ('gǎo', '扌', '提手旁', 13, '左右', '做；弄', ['搞好', '搞清']),
    },
    11: {
        '矩': ('jǔ', '矢', '矢字旁', 9, '左右', '画直角或方形的工具', ['规矩', '矩形']),
        '丫': ('yā', '丨', '竖', 3, '独体', '上端分叉的东西', ['丫头', '树丫']),
        '希': ('xī', '巾', '巾字旁', 7, '上下', '盼望；稀少', ['希望', '希奇']),
        '联': ('lián', '耳', '耳字旁', 12, '左右', '连接；联合', ['联系', '联合']),
        '系': ('xì', '糸', '绞丝底', 7, '上下', '联结；关联', ['联系', '关系']),
        '瘦': ('shòu', '疒', '病字头', 14, '半包围', '肉少；不肥', ['瘦小', '消瘦']),
        '罢': ('bà', '罒', '四字头', 10, '上下', '停止；完毕', ['罢了', '作罢']),
    },
    12: {'碌': ('lù', '石', '石字旁', 13, '左右', '忙；事务繁杂', ['忙碌', '骨碌'])},
    16: {
        '粪': ('fèn', '米', '米字旁', 12, '上下', '屎；肥料', ['牛粪', '粪肥']),
        '辈': ('bèi', '车', '车字底', 12, '上下', '同族人的世代次序', ['长辈', '晚辈']),
    },
    18: {'眠': ('mián', '目', '目字旁', 10, '左右', '睡觉', ['睡眠', '冬眠'])},
    19: {'扮': ('bàn', '扌', '提手旁', 7, '左右', '装成；打扮', ['打扮', '扮演'])},
    24: {
        '裕': ('yù', '衤', '衣字旁', 12, '左右', '丰富；宽绰', ['富裕', '宽裕']),
        '构': ('gòu', '木', '木字旁', 8, '左右', '结成；造', ['构成', '结构']),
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
            end = next(n for n in range(cc, len(lines)) if lines[n] in (ind + '},', ind + '}'))
            last = lines[end] == ind + '}'  # 略读课没有 writeChars，charCards 是最后一项
            assert lines[end - 1] == ind + sp + '}'
            lines[end - 1] = ind + sp + '},'
            blocks = card_blocks(list(CARDS[lesson].items()), ind + sp, sp)
            if last:
                blocks[-1] = ind + sp + '}'
            lines[end:end] = blocks
        with open(path, 'w', encoding='utf-8') as f:
            f.write('\n'.join(lines))


if __name__ == '__main__':
    main()
