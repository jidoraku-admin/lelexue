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
UNIT_OF = {4: 2, 5: 2, 6: 2}  # 第 1、2 课已在 PR #5198 补过，不再重跑

# 字: (拼音, 部首, 部首名, 笔画数, 结构, 释义, 组词)
CARDS = {
    4: {
        '相': ('xiāng', '木', '木字旁', 9, '左右', '彼此；互相', ['相同', '互相']),
    },
    5: {
        '案': ('àn', '木', '木字底', 10, '上下', '办法或计划；事情的记录', ['答案', '方案']),
        '规': ('guī', '见', '见字旁', 8, '左右', '一定的标准或章程', ['规则', '规定']),
        '则': ('zé', '刂', '立刀旁', 6, '左右', '规章；准则', ['规则', '原则']),
    },
    6: {
        '杏': ('xìng', '木', '木字头', 7, '上下', '杏树，也指杏树的果实', ['杏子', '杏花']),
        '票': ('piào', '示', '示字底', 11, '上下', '作凭证的纸片', ['邮票', '车票']),
        '挤': ('jǐ', '扌', '提手旁', 9, '左右', '人或东西紧紧挨着；用力压', ['拥挤', '挤满']),
        '争': ('zhēng', '⺈', '争字头', 6, '上下', '想得到；互相不让', ['争先', '竞争']),
        '频': ('pín', '页', '页字旁', 13, '左右', '次数多，接连不断', ['频繁', '频道']),
        '勾': ('gōu', '勹', '包字头', 4, '半包围', '用笔画出线条或符号', ['勾画', '勾起']),
        '挖': ('wā', '扌', '提手旁', 9, '左右', '用工具向下或向里掏出东西', ['挖土', '挖掘']),
        '油': ('yóu', '氵', '三点水', 8, '左右', '动物、植物或矿物里的脂肪', ['油菜', '汽油']),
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
            write = list(GRID[str(lesson)]['writeChars'])
            lines[end + 1:we] = [ind + '"writeChars": ['] + [
                ind + sp + '"%s"%s' % (c, ',' if k < len(write) - 1 else '') for k, c in enumerate(write)]
            assert lines[end - 1] == ind + sp + '}'
            lines[end - 1] = ind + sp + '},'
            lines[end:end] = card_blocks(list(CARDS[lesson].items()), ind + sp, sp)
        with open(path, 'w', encoding='utf-8') as f:
            f.write('\n'.join(lines))


if __name__ == '__main__':
    main()
