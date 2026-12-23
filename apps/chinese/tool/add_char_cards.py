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
UNIT_OF = {18: 6, 20: 7, 21: 7}  # 第 1–2、4–6、8、11、12、14–17 课已在 PR #5198、#5206、#5222、#5234、#5320 补过，不再重跑

# 第 8 课写字表里恒圣萌妥轴阁培厘 8 字按位置归第 8 课，但教材第 8 课写字只到「晒」，疑属园地识字，归属核实前不补卡（lesson_kp_map_test 的 cardNotInTextbook 会拦）
DEFER = set('恒圣萌妥轴阁培厘申介绍宗旨占乏')  # 申介绍宗旨占乏按位置归第 12 课，但不在教材第 12 课，疑属园地，同样暂缓

# 字: (拼音, 部首, 部首名, 笔画数, 结构, 释义, 组词)
CARDS = {
    18: {
        '抽': ('chōu', '扌', '提手旁', 8, '左右', '从中拉出来', ['抽出', '抽屉']),
        '严': ('yán', '一', '横', 7, '半包围', '紧密；厉害', ['严寒', '严格']),
        '挡': ('dǎng', '扌', '提手旁', 9, '左右', '拦住；遮住', ['阻挡', '挡住']),
        '坛': ('tán', '土', '提土旁', 7, '左右', '用土石堆成的高台', ['花坛', '论坛']),
        '显': ('xiǎn', '日', '日字头', 9, '上下', '露在外面容易看出来', ['显出', '明显']),
        '苍': ('cāng', '艹', '草字头', 7, '上下', '深绿色；灰白色', ['苍翠', '苍老']),
        '药': ('yào', '艹', '草字头', 9, '上下', '治病的东西', ['药材', '吃药']),
        '材': ('cái', '木', '木字旁', 7, '左右', '原料；木料', ['材料', '药材']),
        '软': ('ruǎn', '车', '车字旁', 8, '左右', '不硬；柔和', ['柔软', '软绵绵']),
        '刮': ('guā', '刂', '立刀旁', 8, '左右', '用刀等贴着物体表面去掉；风吹过', ['刮风', '刮胡子']),
        '捉': ('zhuō', '扌', '提手旁', 10, '左右', '用手抓住', ['捉住', '捉迷藏']),
    },
    20: {
        '孤': ('gū', '子', '子字旁', 8, '左右', '单独一个', ['孤单', '孤舟']),
        '饮': ('yǐn', '饣', '食字旁', 7, '左右', '喝', ['饮水', '饮料']),
        '欲': ('yù', '欠', '欠字旁', 11, '左右', '想要；将要', ['欲望', '欲滴']),
    },
    21: {
        '琴': ('qín', '王', '王字头', 12, '上下', '乐器的一类', ['钢琴', '琴声']),
        '柔': ('róu', '木', '木字底', 9, '上下', '软；不强硬', ['柔软', '温柔']),
        '感': ('gǎn', '心', '心字底', 13, '上下', '觉得；受到影响', ['感动', '感觉']),
        '威': ('wēi', '女', '女字旁', 9, '半包围', '使人敬畏的力量', ['威风', '威力']),
        '鸣': ('míng', '口', '口字旁', 8, '左右', '鸟兽或虫叫；发出声音', ['鸣叫', '鸟鸣']),
        '塘': ('táng', '土', '提土旁', 13, '左右', '水池', ['池塘', '荷塘']),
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
