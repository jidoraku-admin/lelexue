#!/usr/bin/env python3
"""CH-95：给识字表缺卡的字补字卡（只补卡，不动 writeChars；无笔顺，读音待 chinese-char-voice 工作流）。
文本插入，不重排 JSON；自动识别各单元文件的缩进。用法：python3 apps/chinese/tool/add_char_cards.py
"""
import json
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
LEARN = os.path.join(ROOT, 'apps', 'chinese', 'assets', 'tongbian', 'g3a')
GRID = json.load(open(os.path.join(ROOT, 'docs', 'data', 'chinese-g3a-write-chars.json'), encoding='utf-8'))['lessons']

# 课 -> 单元。本批只补教材语境读法已核实的蓝色多音字（少 shào、冲 chòng、处 chǔ、角 jué，见 textbook-alignment/chinese.md 第 394 行）；
# 其余蓝字（中 几 大 应 强 担 答 记 还）与「哩」读音未核，不补。已补的各批字卡见 git 历史。
UNIT_OF = {11: 4, 13: 4, 19: 6}

# 字: (拼音, 部首, 部首名, 笔画数, 结构, 释义, 组词)
CARDS = {
    11: {
        '少': ('shào', '小', '小字头', 4, '上下', '年纪轻；年轻', ['少年', '少先队']),
        '冲': ('chòng', '冫', '两点水', 6, '左右', '对着；向着', ['冲着', '冲鼻']),
    },
    13: {'处': ('chǔ', '夂', '夂字头', 5, '半包围', '相处；办理', ['相处', '处理'])},
    19: {'角': ('jué', '角', '角字旁', 7, '独体', '角色；演员扮演的人物', ['角色', '主角'])},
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
