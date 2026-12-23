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
UNIT_OF = {8: 3, 11: 4}  # 第 1–2、4–6 课已在 PR #5198、#5206 补过，不再重跑

# 第 8 课写字表里恒圣萌妥轴阁培厘 8 字按位置归第 8 课，但教材第 8 课写字只到「晒」，疑属园地识字，归属核实前不补卡（lesson_kp_map_test 的 cardNotInTextbook 会拦）
DEFER = set('恒圣萌妥轴阁培厘')

# 字: (拼音, 部首, 部首名, 笔画数, 结构, 释义, 组词)
CARDS = {
    8: {
        '屋': ('wū', '尸', '尸字头', 9, '半包围', '房子', ['房屋', '屋子']),
        '板': ('bǎn', '木', '木字旁', 8, '左右', '片状的硬东西', ['木板', '黑板']),
        '准': ('zhǔn', '冫', '两点水', 10, '左右', '允许；一定的标准', ['准备', '标准']),
        '备': ('bèi', '夂', '折文头', 8, '上下', '事先安排好', ['准备', '预备']),
        '等': ('děng', '竹', '竹字头', 12, '上下', '等候；同样', ['等待', '平等']),
        '暴': ('bào', '日', '日字头', 15, '上下', '突然而猛烈', ['暴雨', '暴风']),
        '钻': ('zuān', '钅', '金字旁', 10, '左右', '用尖的东西打洞或穿过去', ['钻洞', '钻进']),
        '爬': ('pá', '爪', '爪字头', 8, '左右', '手脚并用向上或向前移动', ['爬山', '爬行']),
        '漂': ('piāo', '氵', '三点水', 14, '左右', '浮在水面上', ['漂浮', '漂流']),
        '晒': ('shài', '日', '日字旁', 10, '左右', '太阳光照在物体上', ['晒太阳', '晾晒']),
    },
    11: {
        '普': ('pǔ', '日', '日字底', 12, '上下', '全面；一般', ['普通', '普遍']),
        '式': ('shì', '弋', '弋字头', 6, '半包围', '样子；格式', ['样式', '式样']),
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
