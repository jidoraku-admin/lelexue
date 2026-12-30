"""给 word-go / word-them / draw-some / go-to-shop 补练习题（EN-T-830/832/834）。重跑不重复（按 id 跳过）。"""
import json, os
B = os.path.join(os.path.dirname(__file__), '..', 'assets/data/pep/question_bank')
SRC = {"origin": "original", "generator": "manual", "reference": "人工编写，依据 pep/unitN.json 句型（EN-T-830/832/834 补学练考）"}

def ch(uid, n, pep, v1, lesson, stem, opts, ans, expl, level=2):
    return ('choose', uid, {
        "id": "english.g3.pep.u%02d.ch%03d" % (uid, n), "itemType": "choose",
        "knowledgePoints": [pep], "level": level, "difficulty": level,
        "stem": {"text": stem}, "options": [{"text": o} for o in opts],
        "answer": {"kind": "choice", "index": ans}, "explanation": {"text": expl},
        "source": SRC, "version": 1, "status": "draft", "validation": "passed",
        "lesson": lesson, "knowledgePointsV1": [v1]})

def tr(uid, n, pep, v1, lesson, stem, accepted, expl):
    return ('transform', uid, {
        "id": "english.g3.pep.u%02d.tr%03d" % (uid, n), "itemType": "transform",
        "knowledgePoints": [pep], "level": 3, "difficulty": 3,
        "stem": {"text": stem}, "answer": {"kind": "text", "accepted": accepted},
        "explanation": {"text": expl}, "source": SRC, "version": 1, "status": "draft",
        "validation": "passed", "lesson": lesson, "knowledgePointsV1": [v1]})

P5, V5 = "english.g3.pep.u05.k003", "english.g3.v1.u05.k015"
P6, V6 = "english.g3.pep.u06.k006", "english.g3.v1.u06.k019"
Q = [
    ch(3, 100, "english.g3.pep.u03.k001", "english.g3.v1.u03.k017", 2, "Let's ___ to the zoo! 空格里填：", ["go", "am", "is"], 0, "go 是去，Let's go to the zoo! 是“我们去动物园吧！”", 1),
    ch(4, 100, "english.g3.pep.u04.k003", "english.g3.v1.u04.k015", 2, "We can help ___. （我们可以帮助它们。）空格里填：", ["them", "us", "give"], 0, "them 是“它们”，We can help them. 是“我们可以帮助它们。”", 1),
    ch(5, 100, P5, V5, 2, "想邀请朋友一起画点颜色，应该说：", ["Let's draw some red and pink.", "I like pink.", "What colour is it?"], 0, "邀请别人一起画，用 Let's draw some ___."),
    ch(5, 101, P5, V5, 2, "Let's draw some red and pink. 的意思是？", ["我们来画些红色和粉色吧。", "我喜欢红色和粉色。", "这是什么颜色？"], 0, "draw 是画，some 是一些：我们来画些红色和粉色吧。"),
    ch(5, 102, P5, V5, 2, "Let's ___ some pink. 空格里填：", ["draw", "is", "have"], 0, "Let's draw some ___. 画一些颜色。"),
    ch(5, 103, P5, V5, 2, "朋友说 Let's draw some blue. 你同意，可以接着画哪种颜色？", ["蓝色", "粉色", "黑色"], 0, "Let's draw some blue. 是“我们来画些蓝色吧。”，blue 是蓝色。"),
    tr(5, 100, P5, V5, 2, "写出“我们来画些粉色吧”的句子（首字母大写，加句号）。", ["Let's draw some pink.", "Let's draw some pink", "Let’s draw some pink.", "Let’s draw some pink"], "说 Let's draw some pink."),
    ch(6, 100, P6, V6, 2, "想说“我们去商店吧”，应该说：", ["Let's go to the shop.", "Let's go to the zoo.", "Here you are."], 0, "商店是 shop：Let's go to the shop."),
    ch(6, 101, P6, V6, 2, "Let's go to the shop. 的意思是？", ["我们去商店吧。", "我们去动物园吧。", "我们去学校吧。"], 0, "shop 是商店，go to the shop 是去商店。"),
    ch(6, 102, P6, V6, 2, "Let's go ___ the shop. 空格里填：", ["to", "is", "an"], 0, "go to 是“去”，go to the shop 是去商店。"),
    ch(6, 103, P6, V6, 2, "shop 的意思是？", ["商店", "动物园", "学校"], 0, "shop 是商店。", 1),
    tr(6, 100, P6, V6, 2, "写出“我们去商店吧”的句子（首字母大写，加句号）。", ["Let's go to the shop.", "Let's go to the shop", "Let’s go to the shop.", "Let’s go to the shop", "Let's go to the shop!", "Let’s go to the shop!"], "说 Let's go to the shop."),
]
for kind, u, q in Q:
    f = os.path.join(B, 'unit%d_%s.json' % (u, kind))
    d = json.load(open(f))
    if any(x['id'] == q['id'] for x in d['questions']):
        continue
    d['questions'].append(q)
    json.dump(d, open(f, 'w'), ensure_ascii=False, indent=1)
    open(f, 'a').write('\n')
