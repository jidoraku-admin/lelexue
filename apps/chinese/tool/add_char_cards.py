#!/usr/bin/env python3
"""CH-95：给听写缺卡的写字表字补字卡（无笔顺、无读音，待 CH-93-b/c 补），并把本课写字表字全部并入 writeChars。
文本插入，不重排 JSON。用法：python3 apps/chinese/tool/add_char_cards.py
"""
import json
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
LEARN = os.path.join(ROOT, 'apps', 'chinese', 'assets', 'tongbian', 'g3a')
GRID = json.load(open(os.path.join(ROOT, 'docs', 'data', 'chinese-g3a-write-chars.json'), encoding='utf-8'))['lessons']

# 字: (拼音, 部首, 部首名, 笔画数, 结构, 释义, 组词)
CARDS = {
    1: {
        '飘': ('piāo', '风', '风字旁', 15, '左右', '在空中随风摆动或飞扬', ['飘扬', '飘落']),
        '读': ('dú', '讠', '言字旁', 10, '左右', '看着文字念出声来', ['读书', '朗读']),
        '热': ('rè', '灬', '四点底', 10, '上下', '温度高', ['热闹', '热水']),
        '闹': ('nào', '门', '门字框', 8, '半包围', '吵；场面喧哗欢腾', ['热闹', '闹钟']),
        '粗': ('cū', '米', '米字旁', 11, '左右', '长条东西横截面大；不细', ['粗壮', '粗细']),
        '壮': ('zhuàng', '士', '士字旁', 6, '左右', '身体结实有力', ['粗壮', '强壮']),
        '洁': ('jié', '氵', '三点水', 9, '左右', '干净，没有脏东西', ['洁白', '清洁']),
    },
    2: {
        '狂': ('kuáng', '犭', '反犬旁', 7, '左右', '猛烈；放开了尽情地', ['狂风', '狂欢']),
        '功': ('gōng', '力', '力字旁', 5, '左右', '成绩，做事的成效', ['功劳', '成功']),
        '互': ('hù', '二', '二字旁', 4, '独体', '彼此相对地', ['互相', '互助']),
        '黄': ('huáng', '黄', '黄字头', 11, '上下', '像金子或向日葵花的颜色', ['黄色', '金黄']),
    },
}


def q(s):
    return json.dumps(s, ensure_ascii=False)


def card_blocks(items, pad):
    i = pad + '  '
    blocks = []
    for ch, (p, r, rn, n, st, m, ws) in items:
        blocks.append([
            pad + q(ch) + ': {',
            i + '"pinyin": %s,' % q(p), i + '"radical": %s,' % q(r), i + '"radicalName": %s,' % q(rn),
            i + '"strokeCount": %d,' % n, i + '"structure": %s,' % q(st), i + '"meaning": %s,' % q(m),
            i + '"words": [',
            i + '  ' + (',\n' + i + '  ').join(q(w) for w in ws),
            i + ']',
            pad + '}',
        ])
    for b in blocks[:-1]:
        b[-1] = pad + '},'
    return [ln for b in blocks for ln in b]


def main():
    path = os.path.join(LEARN, 'chinese-learn-unit1.json')
    lines = open(path, encoding='utf-8').read().split('\n')
    for lesson in sorted(CARDS, reverse=True):
        i = next(n for n, s in enumerate(lines) if s == '      "lessonId": "u1-l%d",' % lesson)
        cc = next(n for n in range(i, len(lines)) if lines[n] == '      "charCards": {')
        end = next(n for n in range(cc, len(lines)) if lines[n] == '      },')
        assert lines[end + 1] == '      "writeChars": ['
        we = next(n for n in range(end, len(lines)) if lines[n] == '      ]')
        write = list(GRID[str(lesson)]['writeChars'])
        lines[end + 1:we] = ['      "writeChars": ['] + [
            '        "%s"%s' % (c, ',' if k < len(write) - 1 else '') for k, c in enumerate(write)]
        assert lines[end - 1] == '        }'
        lines[end - 1] = '        },'
        lines[end:end] = card_blocks(list(CARDS[lesson].items()), '        ')
    with open(path, 'w', encoding='utf-8') as f:
        f.write('\n'.join(lines))


if __name__ == '__main__':
    main()
