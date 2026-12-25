# 提示/解析里出现的情境名词，若在题干与选项里一次也没出现，列出供人工复核（启发式，会有误报）
import json, glob, re, os
D = '/home/user/lelexue/apps/math/assets/pep/g3a/data/'
NOUNS = '芹菜 白菜 豆角 月季 菊花 茉莉 丝带 绳子 彩绳 蛋糕 披萨 西瓜 巧克力 苹果 鸡蛋 果汁 铅笔 彩笔 地砖 花坛 蝴蝶结 书签 鱼缸 金鱼 扇 剪刀 三角尺 圆规 手电筒 跳绳 书本 课桌 黑板 钟 飞机 大象 硬币 大米 糖 球 邮票 标本'.split()
for f in sorted(glob.glob(D + 'math-g3-unit0[567]-*items.json')):
    for it in json.load(open(f))['items']:
        if 'stem' not in it: continue
        body = it['stem']['text'] + ''.join(o['text'] for o in it['options'])
        for k in ('hint',):
            h = it['params'].get('hint', '')
            for n in NOUNS:
                if n in h and n not in body:
                    print(os.path.basename(f), it['id'][-8:], '提示含「%s」但题干/选项没有：%s' % (n, h))
        e = it['explanation']['text']
        for n in NOUNS:
            if n in e and n not in body:
                print(os.path.basename(f), it['id'][-8:], '解析含「%s」但题干/选项没有：%s' % (n, e))
