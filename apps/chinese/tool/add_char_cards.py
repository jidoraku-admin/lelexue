#!/usr/bin/env python3
"""CH-95：给识字表缺卡的字补字卡（只补卡，不动 writeChars；无笔顺，读音待 chinese-char-voice 工作流）。
文本插入，不重排 JSON；自动识别各单元文件的缩进。用法：python3 apps/chinese/tool/add_char_cards.py
"""
import json
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
LEARN = os.path.join(ROOT, 'apps', 'chinese', 'assets', 'tongbian', 'g3a')
GRID = json.load(open(os.path.join(ROOT, 'docs', 'data', 'chinese-g3a-write-chars.json'), encoding='utf-8'))['lessons']

# 课 -> 单元。本批只补课文语境读法已核实的蓝色多音字（中弹 zhòng、答应 dā、大夫 dài、担 dān，依 docs/data 词表与课文用词）；
# 其余蓝字（几 应 强 记 还）与「哩」读音未核，不补。已补的各批字卡见 git 历史。
UNIT_OF = {10: 3, 12: 4, 25: 8}

# 字: (拼音, 部首, 部首名, 笔画数, 结构, 释义, 组词)
CARDS = {
    10: {'中': ('zhòng', '丨', '竖', 4, '独体', '正对上；受到', ['中弹', '中奖'])},
    12: {'答': ('dā', '竹', '竹字头', 12, '上下', '回应；应许', ['答应', '答理'])},
    25: {
        '大': ('dài', '大', '大字旁', 3, '独体', '「大夫」指医生', ['大夫']),
        '担': ('dān', '扌', '提手旁', 8, '左右', '用肩挑；承当', ['担心', '担任']),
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
