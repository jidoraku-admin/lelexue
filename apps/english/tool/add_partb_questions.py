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

def v(u,k): return "english.g3.v1.u%02d.k%03d"%(u,k)
def pp(u,k): return "english.g3.pep.u%02d.k%03d"%(u,k)
# (单元, 编号, pep 号, v1 号, 课, 题干, 选项(答案在第 1 个), 解释)
EXTRA = [
 (1,201,pp(1,1),v(1,11),3,"思维导图可以用来：",["把想到的词和句子画成图，理清楚","比赛跑步","给别人打分"],"思维导图是把想到的词句画成图，帮助整理。"),
 (1,202,pp(1,1),v(1,11),3,"想说「我能帮助我的朋友」，应该说：",["I can help my friend.","Nice to meet you.","Bye!"],"help 是帮助，I can help my friend. 是我能帮助我的朋友。"),
 (1,203,pp(1,1),v(1,11),3,"Self-check 里的 I can… 后面写的是：",["自己能做到的事","别人的名字","今天的天气"],"I can… 是「我会……」，写自己学会的事。"),
 (1,204,pp(1,1),v(1,11),3,"Self-check 里选「还要帮忙」是什么意思？",["这条我还没学会，需要帮助","这条我全会了","这条不用做"],"选「还要帮忙」说明这条还要再练或请别人帮忙。"),
 (2,201,pp(2,1),v(2,5),3,"朋友问你 How are you?，你可以回答：",["I'm OK, thank you.","I have a sister.","It's a pen."],"How are you? 是你好吗？，常回答 I'm OK, thank you."),
 (2,202,pp(2,1),v(2,5),3,"How are you? 是在问：",["你好吗？","你叫什么名字？","你几岁？"],"How are you? 是问对方好不好。"),
 (2,203,pp(2,1),v(2,5),3,"How do you do? 和 How are you? 都是：",["打招呼用语","数数用语","告别用语"],"它们都是见面时问候用的。"),
 (2,204,pp(2,1),v(2,5),3,"第一次见面，客气地问候可以说：",["How do you do?","Bye-bye!","Is this your uncle?"],"第一次见面客气地问候用 How do you do?"),
 (2,205,pp(2,2),v(2,12),1,"Look! This is my family. 的意思是：",["看！这是我的家人。","你的家人在哪里？","我没有家人。"],"This is my family. 是这是我的家人。"),
 (2,206,pp(2,2),v(2,12),1,"给朋友看全家福，可以说：",["Look! This is my family.","Bye, Mike!","I like pandas."],"介绍家人用 This is my family."),
 (2,207,pp(2,5),v(2,3),2,"你想说「我有一个阿姨」，应该说：",["I have an aunt.","Is this your aunt?","No, it's my aunt."],"说自己有什么亲人用 I have a/an ___.，aunt 前用 an。"),
 (2,208,pp(2,1),v(2,9),3,"家庭树可以用来：",["介绍家里有哪些人","比谁个子高","算数学题"],"家庭树把家里的人画出来，方便介绍家人。"),
 (2,209,pp(2,1),v(2,9),3,"看着家庭树介绍叔叔，可以说：",["I have an uncle.","Is this your uncle?","Nice to meet you, Mike."],"介绍自己有叔叔：I have an uncle."),
 (2,210,pp(2,1),v(2,9),3,"家庭树上写 mum 和 dad，意思是：",["妈妈和爸爸","姐姐和哥哥","叔叔和阿姨"],"mum 是妈妈，dad 是爸爸。"),
 (2,211,pp(2,1),v(2,9),3,"做完家庭树的 Self-check，还有一条没学会，应该：",["再看一看这条，请别人帮忙","不管它","把它删掉"],"没学会的条目再练一练，可以请老师同学帮忙。"),
 (3,201,pp(3,1),v(3,10),3,"动物图画书可以用来：",["介绍自己喜欢的动物","数数字","比赛跑步"],"图画书把喜欢的动物画出来、说出来。"),
 (3,202,pp(3,1),v(3,10),3,"在图画书里介绍自己喜欢的熊猫，可以说：",["I like pandas.","It is a big family.","Is this your uncle?"],"说喜欢某种动物用 I like ___."),
 (3,203,pp(3,1),v(3,10),3,"Self-check 里，某一条选了「我会了」，说明：",["这条你已经会了","这条你还不会","这条不用学"],"选「我会了」说明这条已经学会。"),
 (3,204,pp(3,1),v(3,17),2,"go 的意思是：",["去","来","坐"],"go 是去。"),
 (3,205,pp(3,1),v(3,17),2,"Let's go to the zoo! 的意思是：",["我们去动物园吧！","我们回家吧！","我们吃饭吧！"],"Let's go to ... 是我们去……吧。"),
 (4,201,pp(4,3),v(4,9),3,"纸花园 Project 里把植物做出来，是为了：",["说一说植物需要什么、怎么长","比赛画画","数一数有几个"],"纸花园是用来介绍植物需要什么、怎么长。"),
 (4,202,pp(4,3),v(4,9),3,"介绍纸花园里的植物，可以说：",["Plants need air, water and sun.","Is this your uncle?","I have a pen."],"Plants need air, water and sun. 是植物需要空气、水和阳光。"),
 (4,203,pp(4,3),v(4,9),3,"做 Self-check 时选「基本会了」，意思是：",["大部分会了，还可以再练练","完全不会","一点都不用学"],"「基本会了」说明还可以再练一练。"),
 (4,204,pp(4,3),v(4,15),2,"them 的意思是：",["它们（他们）","我们","你们"],"them 是它们或他们。"),
 (4,205,pp(4,3),v(4,15),2,"We can help them. 的意思是：",["我们可以帮助它们。","它们可以帮助我们。","我们可以吃它们。"],"help 是帮助，them 是它们。"),
 (5,201,pp(5,3),v(5,3),1,"Yellow and blue make ___.（黄和蓝混在一起）",["green","black","white"],"黄色加蓝色变成绿色。"),
 (5,202,pp(5,3),v(5,3),1,"Red and yellow make ___.（红和黄混在一起）",["orange","blue","green"],"红色加黄色变成橙色。"),
 (5,203,pp(5,3),v(5,3),1,"Red and blue make purple. 的意思是：",["红色和蓝色混在一起变成紫色。","我喜欢红色和蓝色。","紫色在哪里？"],"make 是变出、做成。"),
 (5,204,pp(5,3),v(5,9),3,"颜色书可以用来：",["记下并说出自己看到和喜欢的颜色","算数学题","做早饭"],"颜色书是记录和说出颜色的。"),
 (5,205,pp(5,3),v(5,9),3,"颜色书里写 I like green. 的意思是：",["我喜欢绿色。","这是什么颜色？","绿色在哪里？"],"I like ___. 是我喜欢……。"),
 (5,206,pp(5,3),v(5,9),3,"做完 Self-check，有一条是「还要帮忙」，下一步最好：",["回去再练，或请老师同学帮忙","不管它","把它擦掉"],"没学会的再练一练。"),
 (6,201,pp(6,1),v(6,12),3,"生日卡上常写的祝福是：",["Happy birthday!","Be careful!","Sit down."],"Happy birthday! 是生日快乐。"),
 (6,202,pp(6,1),v(6,12),3,"生日卡上写 Happy birthday! 的意思是：",["生日快乐！","再见！","请进！"],"Happy birthday! 是生日快乐。"),
 (6,203,pp(6,1),v(6,12),3,"下面哪句可以检查「我会问年龄」？",["How old are you?","What colour is it?","Is this your uncle?"],"问年龄用 How old are you?"),
]
for u,n,pe,v1,lesson,stem,opts,expl in EXTRA:
    Q.append(ch(u,n,pe,v1,lesson,stem,opts,0,expl))

EXTRA2 = [
 (1,301,pp(1,1),v(1,19),2,"can 的意思是：",["会、能够","去","坐"],"can 表示「会、能」。"),
 (1,302,pp(1,1),v(1,19),2,"想说「我会帮助别人」，应该说：",["I can help.","Help I can.","I help can."],"I can + 动作词，表示我会做某事。"),
 (1,303,pp(1,1),v(1,19),2,"I can share. 的意思是：",["我会分享。","我喜欢分享。","我不会分享。"],"I can share. 是我会分享。"),
 (2,301,pp(2,1),v(2,16),2,"I have a big family. 的意思是：",["我有一个大家庭。","我有一个小家庭。","我是一个大家庭。"],"have 是有，big 是大的。"),
 (2,302,pp(2,1),v(2,16),2,"big 的意思是：",["大的","小的","新的"],"big 是大的。"),
 (5,301,pp(5,3),v(5,8),2,"Go! 的意思是：",["走！（可以通过）","停！","小心！"],"Go! 是走、可以通过。"),
 (5,302,pp(5,3),v(5,8),2,"Be careful! 的意思是：",["小心！","再用一次！","快走！"],"Be careful! 是小心。"),
 (5,303,pp(5,3),v(5,8),2,"Use again! 的意思是：",["再用一次！","别用了！","小心用！"],"Use again! 是再用一次。"),
 (5,304,pp(5,3),v(5,8),2,"绿灯亮了，可以说：",["Go!","No!","Use again!"],"绿灯表示可以走：Go!"),
 (6,301,pp(6,1),v(6,15),1,"I'm six years old. 的意思是：",["我六岁了。","我六年级了。","我有六个。"],"years old 表示几岁。"),
 (6,302,pp(6,1),v(6,15),1,"How old are you? 问的是：",["年龄","名字","颜色"],"How old 问几岁。"),
]
for u,n,pe,v1,lesson,stem,opts,expl in EXTRA2:
    Q.append(ch(u,n,pe,v1,lesson,stem,opts,0,expl))
for kind, u, q in Q:
    f = os.path.join(B, 'unit%d_%s.json' % (u, kind))
    d = json.load(open(f))
    if any(x['id'] == q['id'] for x in d['questions']):
        continue
    d['questions'].append(q)
    json.dump(d, open(f, 'w'), ensure_ascii=False, indent=1)
    open(f, 'a').write('\n')
