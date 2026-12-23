#!/usr/bin/env python3
"""CH-95：给识字表缺卡的字补字卡（只补卡，不动 writeChars；无笔顺，读音待 chinese-char-voice 工作流）。
文本插入，不重排 JSON；自动识别各单元文件的缩进。用法：python3 apps/chinese/tool/add_char_cards.py
"""
import json
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
LEARN = os.path.join(ROOT, 'apps', 'chinese', 'assets', 'tongbian', 'g3a')
GRID = json.load(open(os.path.join(ROOT, 'docs', 'data', 'chinese-g3a-write-chars.json'), encoding='utf-8'))['lessons']

# 课 -> 单元。本批只补课文语境读法已核实的蓝色多音字（记 jì，哩 lī 依 chinese-unit7 第 21 课已定读音）；
# 几 jī、还 huán 依 recount-3 页图核对结论；强 禁读法未核，不补。已补的各批字卡见 git 历史。
UNIT_OF = {9: 3, 26: 8}

# 字: (拼音, 部首, 部首名, 笔画数, 结构, 释义, 组词)
CARDS = {
    9: {'几': ('jī', '几', '几字旁', 2, '独体', '「几乎」，差不多', ['几乎'])},
    26: {'还': ('huán', '辶', '走之旁', 7, '半包围', '归还；返回', ['还书', '归还'])},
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
