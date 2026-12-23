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
UNIT_OF = {22: 7, 24: 8, 25: 8}  # 第 1–2、4–6、8、11、12、14–18、20、21 课已在 PR #5198、#5206、#5222、#5234、#5320、#5329 补过，不再重跑

# 第 8 课写字表里恒圣萌妥轴阁培厘 8 字按位置归第 8 课，但教材第 8 课写字只到「晒」，疑属园地识字，归属核实前不补卡（lesson_kp_map_test 的 cardNotInTextbook 会拦）
DEFER = set('恒圣萌妥轴阁培厘申介绍宗旨占乏螺螃蟹鲤鲫鲨')  # 申介绍宗旨占乏按位置归第 12 课，但不在教材第 12 课，疑属园地，同样暂缓；螺螃蟹鲤鲫鲨按位置归第 22 课，但不在教材第 22 课，疑属园地，同样暂缓；梨在第 5 单元已有卡与笔顺、读音，这里只补第 22 课的卡

# 字: (拼音, 部首, 部首名, 笔画数, 结构, 释义, 组词)
CARDS = {
    22: {
        '虾': ('xiā', '虫', '虫字旁', 9, '左右', '生活在水里的小动物', ['鱼虾', '虾米']),
        '昆': ('kūn', '日', '日字头', 8, '上下', '昆虫；后代', ['昆虫']),
        '仅': ('jǐn', '亻', '单人旁', 4, '左右', '只；才', ['不仅', '仅仅']),
        '荣': ('róng', '艹', '草字头', 9, '上下', '光荣；草木茂盛', ['光荣', '繁荣']),
        '枯': ('kū', '木', '木字旁', 9, '左右', '草木干了；没有水分', ['枯草', '枯叶']),
        '态': ('tài', '心', '心字底', 8, '上下', '样子；状况', ['姿态', '态度']),
        '刺': ('cì', '刂', '立刀旁', 8, '左右', '尖的东西；用尖东西戳', ['刺猬', '针刺']),
        '梨': ('lí', '木', '木字底', 11, '上下', '一种水果', ['梨子', '雪梨']),
        '部': ('bù', '阝', '右耳旁', 10, '左右', '部分；机关或单位', ['部分', '全部']),
        '秘': ('mì', '禾', '禾木旁', 10, '左右', '不公开的；隐藏的', ['秘密', '神秘']),
    },
    24: {
        '念': ('niàn', '心', '心字底', 8, '上下', '想；惦记', ['想念', '纪念']),
        '考': ('kǎo', '耂', '老字头', 6, '上下', '测验；检查', ['考试', '考查']),
        '试': ('shì', '讠', '言字旁', 8, '左右', '尝；测验', ['考试', '试试']),
        '退': ('tuì', '辶', '走之旁', 9, '半包围', '向后；离开', ['后退', '退步']),
        '努': ('nǔ', '力', '力字底', 7, '上下', '用力；尽力', ['努力']),
        '单': ('dān', '丷', '两点头', 8, '上下', '只有一个；不复杂', ['单独', '简单']),
        '留': ('liú', '田', '田字底', 10, '上下', '不走；保存', ['留下', '留念']),
        '度': ('dù', '广', '广字旁', 9, '半包围', '过；程度', ['度过', '长度']),
        '奋': ('fèn', '大', '大字头', 8, '上下', '振作；用力', ['奋斗', '兴奋']),
    },
    25: {
        '夺': ('duó', '大', '大字头', 6, '上下', '用力抢；争先取得', ['夺取', '争夺']),
        '秒': ('miǎo', '禾', '禾木旁', 9, '左右', '时间单位；很短的时间', ['秒针', '一秒']),
        '睁': ('zhēng', '目', '目字旁', 12, '左右', '把眼睛张开', ['睁开', '睁眼']),
        '眨': ('zhǎ', '目', '目字旁', 9, '左右', '眼睛一闭一开', ['眨眼', '眨巴']),
        '瞪': ('dèng', '目', '目字旁', 17, '左右', '睁大眼睛看', ['瞪眼', '瞪大']),
        '瞅': ('chǒu', '目', '目字旁', 12, '左右', '看', ['瞅见', '瞅着']),
        '怒': ('nù', '心', '心字底', 9, '上下', '生气；气势旺盛', ['发怒', '怒火']),
        '眶': ('kuàng', '目', '目字旁', 11, '左右', '眼睛的周围', ['眼眶']),
        '呆': ('dāi', '口', '口字头', 7, '上下', '发愣；不灵活', ['发呆', '呆住']),
        '睹': ('dǔ', '目', '目字旁', 13, '左右', '看见', ['目睹']),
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
