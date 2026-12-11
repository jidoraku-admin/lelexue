import json, shutil, os

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
lines = ["字之森凉，枫落，径黄。", "小芽：“{玩家}，枫落，飘！”", "枫叶婆婆招：“挑，列准！”",
         "小芽：“朗读，吟，韵。”", "枫落，列准，朗朗。", "枫叶婆婆喜：“凉爽，深！”"]
roles = ["旁白", "小芽", "枫叶婆婆", "小芽", "旁白", "枫叶婆婆"]
story = {
    "chapter": 4, "unit": 2, "theme": "金秋时节",
    "note": "CH-50（语文-157，#4）：第 4 章（第 2 单元）剧情正文，原创；镜头对应 docs/product/chinese-unit2-8-story-art-voice-script.md 第 3 节 4-1…4-6。正文用字须全部属 chinese-g3a-char-lists.json（识字表+写字表）或豁免名单（0039 裁-8）。章名为界面标签，不属正文。",
    "exempt": ["小芽", "枫叶婆婆", "字之森", "{玩家}"],
    "exemptNote": "小芽为总监定稿角色名；枫叶婆婆为脚本第 2 节新增居民名（CH-50-d 定稿，CH-RV-76）；字之森为世界观专有名词；{玩家}为界面占位符。",
    "newChars": "枫落挑列朗韵吟爽凉深径", "lines": lines}


def w(p, o):
    open(p, 'w', encoding='utf-8').write(json.dumps(o, ensure_ascii=False, indent=2) + "\n")


w('docs/data/chinese-story-ch4.json', story)
shutil.copy('docs/data/chinese-story-ch4.json', 'apps/chinese/assets/data/chinese-story-ch4.json')
man = {"chapter": 4, "source": "docs/data/chinese-story-ch4.json",
       "note": "CH-50（语文-157）第 4 章配音稿清单，供 CI 离线 TTS（决定 0068 的 Piper）生成；仅含剧情正文，无学生数据。玩家占位符朗读为“小朋友”。上线前总监验收（0026）。",
       "status": "audio-pending",
       "lines": [{"id": "ch4-%02d" % (i + 1), "file": "ch4-%02d.wav" % (i + 1), "role": r,
                  "text": l.replace("{玩家}", "小朋友")} for i, (l, r) in enumerate(zip(lines, roles))]}
w('docs/data/chinese-story-ch4-voice-manifest.json', man)

# ---- 配图（6 镜，1280×720，无文字、无动画）----
S = 'stroke="#2b2118" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"'
defs = ('<defs><g id="ya" %s><path d="M0 -60 C-5 -85 -30 -90 -35 -75 C-20 -70 -8 -66 0 -60 Z M0 -60 C5 -90 28 -98 38 -85 C25 -78 10 -72 0 -60 Z" fill="#7bc96f"/>'
        '<circle r="55" fill="#ffe9b8"/><rect x="-30" y="55" width="60" height="50" rx="14" fill="#9bd37c"/><path d="M-14 15 Q0 28 14 15" fill="none"/>'
        '<circle cx="-18" cy="-5" r="3" fill="#2b2118"/><circle cx="18" cy="-5" r="3" fill="#2b2118"/></g>'
        '<g id="lf" %s><path d="M0 -30 L10 -12 L30 -16 L18 2 L28 22 L8 16 L0 34 L-8 16 L-28 22 L-18 2 L-30 -16 L-10 -12 Z" fill="#e8892b"/></g>'
        '<g id="po" %s><path d="M0 -70 L18 -40 L50 -48 L34 -14 L60 10 L28 14 L20 50 L0 26 L-20 50 L-28 14 L-60 10 L-34 -14 L-50 -48 L-18 -40 Z" fill="#f2b233"/>'
        '<ellipse cy="40" rx="42" ry="56" fill="#f2b233"/><path d="M0 -20 L0 80" fill="none"/><circle cx="-12" cy="22" r="3" fill="#2b2118"/><circle cx="12" cy="22" r="3" fill="#2b2118"/><path d="M-8 36 Q0 44 8 36" fill="none"/></g></defs>') % (S, S, S)
bg = '<rect width="1280" height="720" fill="#fff1d0"/><rect y="470" width="1280" height="250" fill="#e9c97f"/><path d="M0 470 Q320 430 640 470 T1280 470 L1280 500 L0 500 Z" fill="#d8b365"/>'


def leaf(x, y, s=1.0, r=0):
    return '<use href="#lf" transform="translate(%d %d) rotate(%d) scale(%.2f)"/>' % (x, y, r, s)


def ya(x, y, s=1.3):
    return '<use href="#ya" transform="translate(%d %d) scale(%.2f)"/>' % (x, y, s)


def po(x, y, s=1.6):
    return '<use href="#po" transform="translate(%d %d) scale(%.2f)"/>' % (x, y, s)


def tree(x):
    return ('<rect x="%d" y="180" width="70" height="300" rx="24" fill="#9a7048" %s/><circle cx="%d" cy="170" r="110" fill="#e8892b" %s/>' % (x, S, x + 35, S))


path = '<path d="M520 720 Q620 600 700 470 L760 470 Q760 600 900 720 Z" fill="#f2b233" opacity="0.7"/>'
scenes = {
    1: bg + tree(120) + tree(1060) + path + ''.join(leaf(300 + 90 * i, 560 + 20 * (i % 2), 0.8, 20 * i) for i in range(9)),
    2: bg + tree(1060) + ya(520, 470) + ''.join(leaf(x, y, 0.7, r) for x, y, r in [(470, 330, 20), (640, 280, 60), (760, 400, 100), (330, 420, 40)]),
    3: bg + tree(120) + po(900, 440, 1.7) + ya(420, 470) + path,
    4: bg + tree(1060) + ya(450, 470) + po(880, 450, 1.5) + '<path d="M600 250 Q630 220 660 250 M630 200 Q660 170 690 200 M580 300 Q610 270 640 300" fill="none" stroke="#2b2118" stroke-width="6" stroke-linecap="round"/>',
    5: bg + '<circle cx="1000" cy="170" r="110" fill="#e8892b" ' + S + '/><rect x="965" y="180" width="70" height="300" rx="24" fill="#9a7048" ' + S + '/>' + ''.join(leaf(x, y, 0.7, r) for x, y, r in [(900, 230, 20), (1080, 250, 60), (1000, 90, 100), (700, 380, 40), (500, 520, 80)]),
    6: bg + tree(120) + po(880, 440, 1.7) + ya(450, 470) + '<path d="M640 300 Q680 260 720 300" fill="none" stroke="#2b2118" stroke-width="6" stroke-linecap="round"/>',
}
os.makedirs('apps/chinese/assets/art/story/ch4', exist_ok=True)
for k, v in scenes.items():
    open('apps/chinese/assets/art/story/ch4/4-%d.svg' % k, 'w', encoding='utf-8').write(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1280 720" width="1280" height="720">' + defs + v + '</svg>')
