#!/usr/bin/env python3
"""CH-95：给听写缺卡的写字表字补字卡（无笔顺、无读音，待 CH-93-b/c 补），并把本课写字表字全部并入 writeChars。
文本插入，不重排 JSON；自动识别各单元文件的缩进。用法：python3 apps/chinese/tool/add_char_cards.py
"""
import json
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
LEARN = os.path.join(ROOT, 'apps', 'chinese', 'assets', 'tongbian', 'g3a')
GRID = json.load(open(os.path.join(ROOT, 'docs', 'data', 'chinese-g3a-write-chars.json'), encoding='utf-8'))['lessons']

# 课 -> 单元。第 1–2、4–6、8（教材第 8 课部分）、11、12、14–18、20–22、24、25 课已在 PR #5198、#5206、#5222、#5234、#5320、#5329、#5337 补过，不再重跑。
# 本次（园地识字加油站 21 字）：恒圣萌妥轴阁培厘（园地三）、申介绍宗旨占乏（园地四）、螺螃蟹鲤鲫鲨（园地七），
# 按写字表归属（docs/data/chinese-g3a-write-chars.json）挂在第 8、12、22 课；lesson_kp_map 的 cardNotInTextbook 把后接园地的识字加油站字算作本课教材字。
UNIT_OF = {8: 3, 12: 4, 22: 7}
DEFER = set()

# 字: (拼音, 部首, 部首名, 笔画数, 结构, 释义, 组词)
CARDS = {
    8: {
        '恒': ('héng', '忄', '竖心旁', 9, '左右', '长久；固定不变', ['恒心', '永恒']),
        '圣': ('shèng', '土', '土字底', 5, '上下', '最崇高的；神圣', ['神圣', '圣地']),
        '萌': ('méng', '艹', '草字头', 11, '上下', '植物发芽；开始发生', ['萌发', '萌芽']),
        '妥': ('tuǒ', '女', '女字底', 7, '上下', '合适；稳当', ['妥当', '妥善']),
        '轴': ('zhóu', '车', '车字旁', 9, '左右', '穿在轮子中间的圆杆', ['车轴', '轴心']),
        '阁': ('gé', '门', '门字框', 9, '半包围', '楼房；一种建筑', ['阁楼', '楼阁']),
        '培': ('péi', '土', '提土旁', 11, '左右', '把土堆在根部；养育', ['培植', '培养']),
        '厘': ('lí', '厂', '厂字头', 9, '半包围', '长度单位', ['厘米']),
    },
    12: {
        '申': ('shēn', '田', '田字旁', 5, '独体', '说明；提出', ['申请', '申明']),
        '介': ('jiè', '人', '人字头', 4, '上下', '处在两者之间；使互相认识', ['介绍', '中介']),
        '绍': ('shào', '纟', '绞丝旁', 8, '左右', '接续；使认识', ['介绍']),
        '宗': ('zōng', '宀', '宝盖头', 8, '上下', '家族；主要的目的', ['宗旨', '祖宗']),
        '旨': ('zhǐ', '日', '日字底', 6, '上下', '目的；意义', ['宗旨', '主旨']),
        '占': ('zhàn', '卜', '卜字头', 5, '上下', '占据；取得', ['占有', '占领']),
        '乏': ('fá', '丿', '撇', 4, '独体', '缺少；疲倦', ['缺乏', '疲乏']),
    },
    22: {
        '螺': ('luó', '虫', '虫字旁', 17, '左右', '有螺旋纹壳的软体动物', ['海螺', '田螺']),
        '螃': ('páng', '虫', '虫字旁', 16, '左右', '用于「螃蟹」', ['螃蟹']),
        '蟹': ('xiè', '虫', '虫字底', 19, '上下', '身体有硬壳、横着爬的水生动物', ['螃蟹', '河蟹']),
        '鲤': ('lǐ', '鱼', '鱼字旁', 15, '左右', '一种淡水鱼', ['鲤鱼']),
        '鲫': ('jì', '鱼', '鱼字旁', 15, '左右', '一种淡水鱼', ['鲫鱼']),
        '鲨': ('shā', '鱼', '鱼字旁', 15, '左右', '一种凶猛的大型海鱼', ['鲨鱼']),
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
