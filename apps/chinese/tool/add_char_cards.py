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
UNIT_OF = {12: 4, 14: 5}  # 第 1–2、4–6、8、11 课已在 PR #5198、#5206、#5222 补过，不再重跑

# 第 8 课写字表里恒圣萌妥轴阁培厘 8 字按位置归第 8 课，但教材第 8 课写字只到「晒」，疑属园地识字，归属核实前不补卡（lesson_kp_map_test 的 cardNotInTextbook 会拦）
DEFER = set('恒圣萌妥轴阁培厘申介绍宗旨占乏')  # 申介绍宗旨占乏按位置归第 12 课，但不在教材第 12 课，疑属园地，同样暂缓

# 字: (拼音, 部首, 部首名, 笔画数, 结构, 释义, 组词)
CARDS = {
    12: {
        '另': ('lìng', '口', '口字旁', 5, '左右', '别的；另外', ['另外', '另一个']),
        '及': ('jí', '又', '又字旁', 3, '独体', '赶上；到', ['及时', '来不及']),
        '卷': ('juǎn', '卩', '单耳旁', 8, '上下', '把东西弯转裹成圆筒', ['卷起', '卷尺']),
        '救': ('jiù', '攵', '反文旁', 11, '左右', '帮助人脱离危险', ['救人', '救命']),
        '命': ('mìng', '口', '口字旁', 8, '上下', '生命；性命', ['生命', '救命']),
        '管': ('guǎn', '竹', '竹字头', 14, '上下', '管理；负责', ['管理', '不管']),
        '刚': ('gāng', '刂', '立刀旁', 6, '左右', '才；恰好', ['刚才', '刚好']),
    },
    14: {
        '亲': ('qīn', '立', '立字旁', 9, '上下', '关系近；亲人', ['亲人', '亲切']),
        '祖': ('zǔ', '礻', '示字旁', 9, '左右', '父母亲的上一辈', ['祖先', '祖国']),
        '羽': ('yǔ', '羽', '羽字旁', 6, '独体', '鸟的羽毛', ['羽毛', '羽翼']),
        '翠': ('cuì', '羽', '羽字头', 14, '上下', '青绿色', ['翠绿', '翠鸟']),
        '蓝': ('lán', '艹', '草字头', 13, '上下', '像晴朗天空的颜色', ['蓝天', '蓝色']),
        '静': ('jìng', '青', '青字旁', 14, '左右', '不出声；不动', ['安静', '寂静']),
        '悄': ('qiāo', '忄', '竖心旁', 10, '左右', '没有声音', ['悄悄', '悄声']),
        '吞': ('tūn', '口', '口字底', 7, '上下', '整个咽下去', ['吞下', '吞食']),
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
