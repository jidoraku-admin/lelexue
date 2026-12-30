#!/usr/bin/env python3
"""EN-T-327：生成 docs/data/english-pep-g3a-lesson-kp-map.json。

教材知识点（单元→板块→知识点→页码→关键词）写在下方 U 表，依据
docs/planning/textbook-alignment/english.md 第一节（对教材文本逐页核对；
课本页 = PDF 页 − 5）。产品内容对照（学页课号、题库题号）由脚本按关键词比对生成。
只记知识点名称、字词、句型与页码，不含教材原文（0003/0012）。

用法（在仓库根目录）：python3 -I apps/english/tool/gen_kp_map.py
"""
import glob
import json
import os
import re

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
ASSETS = os.path.join(ROOT, "apps", "english", "assets")
OUT = os.path.join(ROOT, "docs", "data", "english-pep-g3a-lesson-kp-map.json")

# 单元 -> (单元名, Big Question, [(板块, 板块标题, [(id, 名称, 页码, 类型, 关键词)])])
U = {
    1: ("Making friends", "How do we make friends?", [
        ("A", "How do we greet friends?", [
            ("hello-hi", "打招呼", "p4", "sentence", ["Hello", "Hi"]),
            ("introduce", "说名字与自我介绍", "p4", "sentence", ["I'm", "My name is"]),
            ("nice-to-meet", "初次见面问候", "p4", "sentence", ["Nice to meet you"]),
            ("body-words", "身体部位词", "p5", "word", ["ear", "eye", "mouth", "hand", "arm"]),
            ("listen-do", "Listen and do 指令", "p5", "sentence", ["Listen!", "Smile!", "Bye"]),
            ("listen-do-cmds", "Listen and do 其余指令（眼、耳、口、手、手臂）", "p5", "sentence",
             ["Look into my eyes", "Point to your ear", "Point to your mouth", "Wave your hand", "Wave your arm"]),
            ("letters-a-d", "Letters and sounds Aa–Dd", "p6", "phonics", ["Aa", "Bb", "Cc", "Dd"]),
        ]),
        ("B", "How can we be a good friend?", [
            ("share-thanks", "Oh no! / It's OK. / We can share. / Thank you", "p7", "sentence",
             ["Oh no", "It's OK", "We can share", "Thank"]),
            ("good-friend-verbs", "做好朋友的动作词", "p8", "word", ["smile", "listen", "help", "share"]),
            ("start-to-read", "Start to read：say、friend、good", "p9", "word", ["say", "friend", "good"]),
        ]),
        ("C", "Project 与 Self-check", [
            ("project-self", "Project 交友思维导图与 Self-check", "p10-11", "project", ["思维导图", "Self-check"]),
        ]),
        ("R", "Reading time", [
            ("reading", "Reading time（Zoom 的故事）", "p12-13", "reading", ["Reading time"]),
        ]),
    ]),
    2: ("Different families", "What makes a family?", [
        ("A", "Who lives with you?", [
            ("this-is", "This is my ___. / Nice to meet you", "p16", "sentence",
             ["This is my", "Nice to meet you"]),
            ("family-words-a", "家人词 grandma、grandpa、mum、dad、sister", "p16-17", "word",
             ["grandma", "grandpa", "mum", "dad", "sister", "grandmother", "mother",
              "father", "grandfather", "me"]),
            ("greet-chant", "chant：How do you do? / How are you?", "p17", "sentence",
             ["How do you do", "How are you"]),
            ("letters-e-h", "Letters and sounds Ee–Hh", "p18", "phonics", ["Ee", "Ff", "Gg", "Hh"]),
        ]),
        ("B", "How are families different?", [
            ("is-this-your", "Is this/that your ___? Yes, it is. / No, it's my ___.", "p19", "sentence",
             ["Is this your", "Is that your", "Yes, it is", "No, it's my"]),
            ("family-words-b", "uncle、aunt、cousin、baby sister、brother", "p19-20", "word",
             ["uncle", "aunt", "cousin", "baby sister", "brother"]),
            ("i-have", "I have a/an ___.", "p20", "sentence", ["I have"]),
            ("start-to-read", "Start to read：big/small family、They love each other", "p21", "word",
             ["big", "small", "family", "love each other"]),
        ]),
        ("C", "Project 与 Self-check", [
            ("project-self", "Project 家庭树与 Self-check", "p22-23", "project", ["家庭树", "Self-check"]),
        ]),
        ("R", "Reading time", [
            ("reading", "Reading time", "p24-25", "reading", ["Reading time"]),
        ]),
    ]),
    3: ("Our animal friends", "How are animals different?", [
        ("A", "What pets do you know?", [
            ("pet-dialog", "Good morning! Come in. / I like your dog. / Do you have a pet?", "p28", "sentence",
             ["Do you have a pet", "Yes, I do", "No, I don't", "Come in", "I like your dog"]),
            ("i-like", "I like ___.", "p29", "sentence", ["I like"]),
            ("pet-words", "pet、dog、cat、fish、bird、rabbit", "p28-29", "word",
             ["pet", "dog", "cat", "fish", "bird", "rabbit"]),
            ("listen-do", "Listen and do：run、sleep、sing、hop、swim", "p29", "word",
             ["run", "sleep", "sing", "hop", "swim"]),
            ("letters-i-l", "Letters and sounds Ii–Ll", "p30", "phonics", ["Ii", "Jj", "Kk", "Ll"]),
        ]),
        ("B", "What wild animals do you know?", [
            ("zoo-dialog", "Let's go to the zoo! / What's this? / What's that? It's cute!", "p31", "sentence",
             ["Let's go to the zoo", "What's this", "What's that", "It's cute"]),
            ("wild-words", "panda、red panda、monkey、tiger、elephant、lion、fox、zoo、Miss", "p31-32", "word",
             ["panda", "red panda", "monkey", "tiger", "elephant", "lion", "fox", "zoo", "Miss"]),
            ("its-a-an", "It's a/an ___.", "p32", "sentence", ["It's a", "It's an"]),
            ("start-to-read", "Start to read：giraffe、tall、fast、big、small", "p33", "word",
             ["giraffe", "tall", "fast", "big", "small", "animal"]),
        ]),
        ("C", "Project 与 Self-check", [
            ("project-self", "Project 动物图画书与 Self-check", "p34-35", "project", ["图画书", "Self-check"]),
        ]),
        ("R", "Reading time", [
            ("reading", "Reading time", "p36-37", "reading", ["Reading time"]),
        ]),
    ]),
    4: ("Plants around us", "How do plants and people help each other?", [
        ("A", "What do we get from plants?", [
            ("do-you-like", "Do you like ___? Yes, I do. / No, I don't. I like ___.", "p40", "sentence",
             ["Do you like", "Yes, I do", "No, I don't", "fresh air"]),
            ("fruit-words", "apples、bananas、grapes、oranges、farm、air", "p40-41", "word",
             ["apple", "banana", "grape", "orange", "farm", "air"]),
            ("letters-m-p", "Letters and sounds Mm–Pp", "p42", "phonics", ["Mm", "Nn", "Oo", "Pp"]),
        ]),
        ("B", "How can we help plants?", [
            ("we-can-help", "The school gardens need help. / We can water the flowers. / How can we help?",
             "p43", "sentence", ["need help", "We can water", "We can plant", "plant new trees", "How can we help"]),
            ("plant-words", "sun、air、water、trees、flowers、grass、garden、plant", "p43-44", "word",
             ["sun", "water", "tree", "flower", "grass", "garden", "plant", "school", "new"]),
            ("plants-need", "Plants need air, water and sun.", "p44", "sentence", ["Plants need"]),
            ("start-to-read", "Start to read：Plants can give us many things", "p45", "sentence",
             ["give us", "Plants can give"]),
        ]),
        ("C", "Project 与 Self-check", [
            ("project-self", "Project 纸花园与 Self-check", "p46-47", "project", ["纸花园", "Self-check"]),
        ]),
        ("R", "Reading time", [
            ("reading", "Reading time", "p48-49", "reading", ["Reading time"]),
        ]),
    ]),
    5: ("The colourful world", "Why are colours important?", [
        ("A", "What colours do you see?", [
            ("what-colour", "What colour is it? It's ___.", "p52", "sentence",
             ["What colour is it", "It's green", "It's orange"]),
            ("mix-colours", "Red and blue make purple.", "p52", "sentence", ["make"]),
            ("colour-words-a", "green、blue、purple、brown、yellow、duck、bear、sea", "p52-53", "word",
             ["green", "blue", "purple", "brown", "yellow", "duck", "bear", "sea"]),
            ("letters-q-u", "Letters and sounds Qq–Uu", "p54", "phonics", ["Qq", "Rr", "Ss", "Tt", "Uu"]),
        ]),
        ("B", "How do colours help us?", [
            ("colours-you-like", "What colours do you like? I like red and pink.", "p55", "sentence",
             ["What colours do you like", "I like red and pink"]),
            ("colour-words-b", "pink、orange、red、white、black、colour、draw、some（colour、orange、red 首现 p52）", "p55-56", "word",
             ["pink", "orange", "red", "white", "black", "colour", "draw", "some"]),
            ("listen-do", "Listen and do：Black, black, sit down 类动作指令", "p56", "sentence",
             ["sit down"]),
            ("start-to-read", "Start to read：颜色含义与混色（No!、Go!、Be careful、Use again!）", "p57", "reading",
             ["No!", "Go!", "Be careful", "Use again"]),
        ]),
        ("C", "Project 与 Self-check", [
            ("project-self", "Project 颜色书与 Self-check", "p58-59", "project", ["颜色书", "Self-check"]),
        ]),
        ("R", "Reading time", [
            ("reading", "Reading time", "p60-61", "reading", ["Reading time"]),
        ]),
    ]),
    6: ("Useful numbers", "Why are numbers important?", [
        ("A", "When do we use numbers?", [
            ("how-old", "How old are you? I'm five years old. Me too.", "p64", "sentence",
             ["How old are you", "years old", "Me too"]),
            ("numbers-1-5", "one、two、three、four、five", "p64-65", "word",
             ["one", "two", "three", "four", "five"]),
            ("letters-v-z", "Letters and sounds Vv–Zz", "p66", "phonics", ["Vv", "Ww", "Xx", "Yy", "Zz"]),
        ]),
        ("B", "How useful are numbers?", [
            ("how-many", "How many ___? Two. / Three.", "p67", "sentence", ["How many"]),
            ("yuan", "I have ten yuan. / That's ten yuan, please. / Here you are.", "p67-68", "sentence",
             ["yuan", "Here you are"]),
            ("numbers-6-10", "six、seven、eight、nine、ten", "p67-68", "word",
             ["six", "seven", "eight", "nine", "ten"]),
            ("chant-body", "Listen and chant：数身体部位与动物腿数（含 head、child、spider）", "p68", "sentence",
             ["Listen and chant", "legs", "bee", "wings", "eyes", "toes", "head", "child", "spider"]),
            ("odd-even", "odd / even 单双数分组", "p69", "word", ["odd", "even"]),
            ("start-to-read", "Start to read：o'clock、Happy birthday、cut、eat、cake、It's seven o'clock、Hurry!", "p69", "word",
             ["o'clock", "Happy birthday", "cut", "eat", "cake", "Hurry"]),
        ]),
        ("C", "Project 与 Self-check", [
            ("project-self", "Project 生日卡与 Self-check", "p70-71", "project", ["生日卡", "Self-check"]),
        ]),
        ("R", "Reading time", [
            ("reading", "Reading time", "p72-73", "reading", ["Reading time"]),
        ]),
    ]),
}


# ---------------------------------------------------------------------------
# 2026-12-30 按 Lisa 教材复核结果（docs/planning/mastery-audit/kp-review-english.md，
# PR #8706 分支）改定。口径（总监已定）：课本要求学会的新知识/字词/技能建点；
# Revision、整理不引入新内容的不建点，挂到原点（用于单元复习与单元测试）；
# 活动、课堂常用句、阅读材料按「了解点」处理（class=C，requirement=activity，不要求必做题）。
# 新增点产品暂无对应内容的，由下面的比对如实记为 status=gap，不伪造命中。
# 字段：class A/B/C（standard.md 第二节）；reviewChange 新增/改/挂注；verify 待核；
#       attached 挂注（挂到原点的内容，不单独建点）；alsoPages 另有页码（pages 须保持 pN 或 pN-M）。
# ---------------------------------------------------------------------------
REV = "kp-review-english 2026-12-30"
ACT = "课本里的活动，不要求掌握，不考拼写（kp-review-english 2026-12-30）"


def act(pid, name, pages, terms):
    return (pid, name, pages, "activity", terms,
            {"class": "C", "requirement": "activity", "requirementNote": ACT, "reviewChange": "新增"})


def letters(u, sound, read, extra_note=None):
    """Letters and sounds 子项：字母音与例词（B）、拼读词（A）；Listen and circle 等挂注到原点。"""
    n = "" if not extra_note else extra_note
    return [
        ("letters-sounds", "Letters and sounds 字母音与例词" + n, None, "phonics-sound", sound,
         {"class": "B", "reviewChange": "新增"}),
        ("letters-read", "Letters and sounds：Can you read the words（拼读）", None, "phonics-read", read,
         {"class": "A", "reviewChange": "新增"}),
    ]


OPEN = lambda pages, song: act("open", "开篇页：Look and think、Let's chant、Let's sing（" + song + "）",
                               pages, ["Look and think", "Let's chant", "Let's sing"])

# (单元, 板块) -> 新增点（追加到该板块末尾，开篇页放最前）。pages=None 的字母点用原字母点页码。
ADD = {
    (1, "A"): [
        OPEN("p2-3", "附录 1 p78"),
        ("nice-to-meet-too", "Nice to meet you too（应答）", "p4", "sentence", ["Nice to meet you too"],
         {"class": "A", "reviewChange": "新增"}),
        ("words-name-nice", "词 name、nice", "p4", "word", ["name", "nice"], {"class": "B", "reviewChange": "新增"}),
        act("role-play", "Role-play", "p4", ["Role-play"]),
    ] + letters(1, ["apple", "bag", "bed", "Bob", "cat", "can", "dog", "sad"], ["bad", "cab", "dad"]),
    (1, "B"): [
        ("word-can", "词 can", "p7", "word", ["can"], {"class": "B", "reviewChange": "新增"}),
        act("activities", "Part B 活动：Look and match、Listen and chant（I ___）、Start to read 圈词与 Are you a good friend",
            "p7-9", ["Look and match", "Listen and chant", "Are you a good friend"]),
    ],
    (2, "A"): [
        OPEN("p14-15", "附录 1 My family、Finger family song p78"),
        ("look-family", "Look! This is my family / 词 family", "p17", "sentence",
         ["This is my family", "family"], {"class": "A", "reviewChange": "新增"}),
        act("sing-play", "Listen, sing and play", "p16", ["Listen, sing and play"]),
    ] + letters(2, ["egg", "nest", "fish", "beef", "girl", "pig", "hot", "hat"], ["fed", "gab", "had"]),
    (2, "B"): [
        ("words-have-big", "词 have、big", "p19", "word", ["have", "big"], {"class": "B", "reviewChange": "新增"}),
        act("activities", "Part B 活动：Ask and answer、Listen and chant（I have an uncle）、Start to read 勾家人与画家人",
            "p19-21", ["Ask and answer", "Listen and chant", "Draw your family"]),
    ],
    (3, "A"): [
        OPEN("p26-27", "附录 1 Animal song p78-79"),
        ("good-morning-have", "Good morning! / Yes, I do. I have a ___.", "p28", "sentence",
         ["Good morning", "I have a"], {"class": "A", "reviewChange": "新增"}),
        act("survey", "Do a survey", "p28", ["Do a survey"]),
    ] + letters(3, ["ill", "kid", "job", "jet", "Kim", "kite", "leg", "lion"], ["dig", "Jim", "lab", "led"]),
    (3, "B"): [
        ("word-go", "词 go", "p31", "word", ["go"], {"class": "B", "reviewChange": "新增"}),
        act("activities", "Part B 活动：Play with hand shadows、Listen and chant（What's this?）、Start to read 圈动物与分组",
            "p31-33", ["Play with hand shadows", "Listen and chant", "Circle the animals"]),
    ],
    (4, "A"): [
        OPEN("p38-39", "附录 1 Plants and us p79"),
        act("activities", "Part A 活动：Ask and answer、Listen and chant（水果歌谣）", "p40-41",
            ["Ask and answer", "Listen and chant"]),
    ] + letters(4, ["map", "mum", "new", "fan", "orange", "fox", "pen", "cup"], ["hop", "men", "nap", "pig"]),
    (4, "B"): [
        ("word-them", "词 them（We can help them）", "p45", "word", ["them"], {"class": "B", "reviewChange": "新增"}),
        act("activities", "Part B 活动：Look and talk、Listen and chant（air/water/sun）、Start to read 圈物与说植物",
            "p43-45", ["Look and talk", "Listen and chant", "Circle the things you see"]),
    ],
    (5, "A"): [
        OPEN("p50-51", "附录 1 Colour song p79"),
        act("activities", "Part A 活动：Guess and check、Listen and chant（I see colours）", "p52-53",
            ["Guess and check", "Listen and chant"]),
    ] + letters(5, ["quiet", "queen", "red", "ruler", "see", "bus", "Ted", "sit", "up", "run"],
                ["quit", "rot", "set", "tap", "tub"], "（Qq 的音为 /kw/）"),
    (5, "B"): [
        ("draw-some", "Let's draw some ___", "p55", "sentence", ["Let's draw some"],
         {"class": "A", "reviewChange": "新增"}),
        act("activities", "Part B 活动：Colour and say、Start to read 圈颜色与混色涂色", "p55-57",
            ["Colour and say", "Read, think and colour"]),
    ],
    (6, "A"): [
        OPEN("p62-63", "附录 1 Numbers p79"),
        ("words-old-year", "词 old、year", "p64", "word", ["old", "year"], {"class": "B", "reviewChange": "新增"}),
        act("activities", "Part A 活动：Choose and role-play、Listen and chant（数数）", "p64-65",
            ["Choose and role-play", "Listen and chant"]),
    ] + letters(6, ["van", "vet", "we", "win", "box", "six", "yellow", "yo-yo", "Zip", "quiz"],
                ["vat", "won", "yes", "yum", "zig"]),
    (6, "B"): [
        ("go-to-shop", "go to the shop", "p67", "sentence", ["go to the shop"],
         {"class": "A", "reviewChange": "新增"}),
        act("activities", "Part B 活动：Count and say、Start to read 圈数与分组说数", "p67-69",
            ["Count and say", "Circle the numbers"]),
    ],
}

# 已有点的改动标记（terms/页码/点名已在上面 U 表直接改）。
MODS = {
    "en.g3a.u01.a.listen-do-cmds": {"reviewChange": "改", "reviewNote": "补 Wave your hand（p5）"},
    "en.g3a.u02.b.family-words-b": {"reviewChange": "改", "reviewNote": "页码 p20→p19-20（cousin、brother 首现 p19）"},
    "en.g3a.u03.b.wild-words": {"reviewChange": "改", "reviewNote": "多余：Miss White 改为词 Miss，人名不单列"},
    "en.g3a.u04.b.plant-words": {"reviewChange": "改", "reviewNote": "them 移到 p45 新点 word-them"},
    "en.g3a.u05.b.colour-words-b": {"reviewChange": "改", "alsoPages": ["p52"],
                                    "reviewNote": "colour、orange、red 附录 3 列 p52，另在 p55-56 学"},
    "en.g3a.u05.b.start-to-read": {"reviewChange": "改", "reviewNote": "补 Use again!"},
    "en.g3a.u06.b.numbers-6-10": {"reviewChange": "改", "reviewNote": "页码 p68→p67-68（six、ten 首现 p67）"},
    "en.g3a.u06.b.chant-body": {"reviewChange": "改", "reviewNote": "补 head、child、spider；仍是活动"},
    "en.g3a.u06.b.start-to-read": {"reviewChange": "改", "reviewNote": "补 It's seven o'clock、Hurry!"},
    "en.g3a.u03.a.listen-do": {"class": "C"},
    "en.g3a.u06.b.odd-even": {"class": "C"},
}
MODS["en.g3a.u06.b.chant-body"]["class"] = "C"
# EN-T-511：三个既有活动点的小游戏对应（测试读取；此前靠手工补在 json 里，脚本重跑会丢）。
for _id, _g in (("en.g3a.u03.a.listen-do", "listen_do"), ("en.g3a.u06.b.chant-body", "count_parts"),
                ("en.g3a.u06.b.odd-even", "odd_even")):
    MODS[_id].update({"requirement": "activity", "activityGame": _g,
                      "requirementNote": "课本里的活动，不要求掌握，不考拼写；做成小游戏 %s（EN-T-511），内容自编" % _g})

# 了解类 C（开篇页、活动页）：学页上有一屏「课本小活动」说明（不考）；study 指到该课
ACT_STUDY = {
    "en.g3a.u01.a.open": "u1-a", "en.g3a.u01.a.role-play": "u1-a", "en.g3a.u01.b.activities": "u1-b",
    "en.g3a.u02.a.open": "u2-a", "en.g3a.u02.a.sing-play": "u2-a", "en.g3a.u02.b.activities": "u2-b",
    "en.g3a.u03.a.open": "u3-a", "en.g3a.u03.a.survey": "u3-a", "en.g3a.u03.b.activities": "u3-b",
    "en.g3a.u04.a.open": "u4-a", "en.g3a.u04.a.activities": "u4-a", "en.g3a.u04.b.activities": "u4-b",
    "en.g3a.u05.a.open": "u5-a", "en.g3a.u05.a.activities": "u5-a", "en.g3a.u05.b.activities": "u5-b",
    "en.g3a.u06.a.open": "u6-a", "en.g3a.u06.b.activities": "u6-b",
}

# 挂注：复习/活动/变体句挂到原点，不单独建点（用于单元复习与单元测试）。
LET = "Listen and circle the first sound、Write and say、chant（附录 2）"
ATTACH = {
    "en.g3a.u01.a.introduce": [{"name": "What's your name?（开篇页 p3）", "pages": "p3"}],
    "en.g3a.u01.b.start-to-read": [{"name": "nice to my friends（附录 5）", "pages": "p9"}],
    "en.g3a.u01.a.letters-a-d": [{"name": LET, "pages": "p6"}],
    "en.g3a.u02.a.letters-e-h": [{"name": LET, "pages": "p18"}],
    "en.g3a.u03.a.letters-i-l": [{"name": LET, "pages": "p30"}],
    "en.g3a.u03.a.i-like": [{"name": "I like my dog（chant 页）", "pages": "p29"}],
    "en.g3a.u04.a.do-you-like": [{"name": "Do you like the farm?", "pages": "p40"}],
    "en.g3a.u04.a.letters-m-p": [{"name": LET, "pages": "p42"}],
    "en.g3a.u04.b.we-can-help": [{"name": "We can help them", "pages": "p45"}],
    "en.g3a.u05.a.mix-colours": [{"name": "Blue and yellow make green", "pages": "p52"}],
    "en.g3a.u05.a.letters-q-u": [{"name": LET, "pages": "p54"}],
    "en.g3a.u06.a.letters-v-z": [{"name": "Listen and circle the first sound、Listen and circle the last sound（本页新增）、Write and say、chant（附录 2）",
                                  "pages": "p66"}],
    "en.g3a.u06.b.start-to-read": [{"name": "It's seven o'clock", "pages": "p69"}],
}
# 待核（图内文字，Lisa 上看 PDF 图确认）。
VERIFY = {
    "en.g3a.u04.a.open": "待核：p38 Big Question 文字层有两句不一致（清单现用 How do plants and people help each other?；"
                         "另一句 How do we connect with plants?），需看 p38 图定",
}

# Revision（p74-77）不引入新内容：9 个子操作挂到原点，用于单元复习与单元测试。
REVISION_ITEMS = [
    {"name": "Read aloud", "pages": "p74", "attachTo": ["en.g3a.u01.a.hello-hi"], "verify": "待核：具体对应点需看图"},
    {"name": "Listen and tick", "pages": "p74", "attachTo": ["en.g3a.u01.a.body-words"], "verify": "待核：具体对应点需看图"},
    {"name": "Match the body parts with the pictures", "pages": "p74", "attachTo": ["en.g3a.u01.a.body-words"]},
    {"name": "Look and circle（数量、颜色、帮忙方式）", "pages": "p75",
     "attachTo": ["en.g3a.u06.b.numbers-6-10", "en.g3a.u05.b.colour-words-b", "en.g3a.u04.b.we-can-help"],
     "verify": "待核：具体对应点需看图"},
    {"name": "Choose a picture and act it out", "pages": "p75", "attachTo": ["en.g3a.u01.b.good-friend-verbs"],
     "verify": "待核：具体对应点需看图"},
    {"name": "Listen and chant（Being a good guest）", "pages": "p76", "attachTo": ["en.g3a.u01.b.good-friend-verbs"],
     "verify": "待核：具体对应点需看图"},
    {"name": "Read and talk", "pages": "p76", "attachTo": ["en.g3a.u01.b.start-to-read"],
     "verify": "待核：具体对应点需看图"},
    {"name": "Ask Mum and Dad", "pages": "p77", "attachTo": ["en.g3a.u02.a.family-words-a"],
     "verify": "待核：具体对应点需看图"},
    {"name": "Fill in the blanks and sing a song；Read the list aloud", "pages": "p77", "attachTo": [],
     "verify": "待核：具体对应点需看图"},
]


def apply_additions():
    for (u, part), pts in ADD.items():
        for ptitle_part in U[u][2]:
            if ptitle_part[0] != part:
                continue
            items = ptitle_part[2]
            lt = next((it for it in items if it[3] == "phonics"), None)
            new = []
            for pid, name, pages, kind, terms, ex in pts:
                if pages is None:
                    pages = lt[2]
                new.append((pid, name, pages, kind, terms, ex))
            if new and new[0][0] == "open":
                items[0:0] = [new[0]]
                new = new[1:]
            items.extend(new)


apply_additions()


# 附录与 Revision（课本页，依据 docs/source-texts/english-pep-g3a-frontback-pages.md）。
# 只登记页码与名称，不记教材原文；不要求学页/练习命中（待后续行补内容）。
BACK = [
    ("revision", "Revision Being a good guest", "p74-77", "revision"),
    ("app1-songs", "Appendix 1 Songs", "p78-79", "appendix"),
    ("app2-chants", "Appendix 2 Chants in Letters and sounds", "p80-82", "appendix"),
    ("app3-unit-words", "Appendix 3 Words in each unit", "p83-85", "appendix"),
    ("app4-vocabulary", "Appendix 4 Vocabulary", "p86-88", "appendix"),
    ("app5-expressions", "Appendix 5 Useful expressions", "p89-90", "appendix"),
    ("app6-alphabet", "Appendix 6 The alphabet", "p91", "appendix"),
]


def hit(term, text):
    p = re.escape(term)
    return re.search(r"(?<![A-Za-z])" + p + r"s?(?![A-Za-z])", text, re.I) is not None


def expand_slash(text):
    """把「Point to your ear/mouth」这类合写拆成两句，各自可被匹配（EN-T-370）。
    只在比对文本里追加拆开后的句子，不改原数据。"""
    extra = []
    for m in re.finditer(r"((?:[A-Za-z']+ )+)([A-Za-z']+)/([A-Za-z']+)", text):
        extra.append(m.group(1) + m.group(2))
        extra.append(m.group(1) + m.group(3))
    return text + " " + " ".join(extra) if extra else text


def learn_texts(u):
    """「学」= learn/pep 学页 + cards 词卡 + explain_manifest 讲解（EN-T-370）。"""
    d = json.load(open(os.path.join(ASSETS, "learn/pep/unit%d.json" % u)))
    out = {l["lessonId"]: json.dumps(l, ensure_ascii=False) for l in d["lessons"]}
    cards = json.load(open(os.path.join(ASSETS, "data/pep/cards/unit%d.json" % u)))
    out["cards"] = json.dumps(cards, ensure_ascii=False)
    man = json.load(open(os.path.join(ASSETS, "data/pep/explain_manifest.json")))
    for l in man["lessons"]:
        if l["lessonId"].startswith("u%d-" % u):
            out["explain:" + l["lessonId"]] = json.dumps(l, ensure_ascii=False)
    return {k: expand_slash(v) for k, v in out.items()}


def bank_texts(u):
    out = {}
    pat = os.path.join(ASSETS, "data/pep/question_bank/unit%d_*.json" % u)
    for f in sorted(glob.glob(pat)):
        for q in json.load(open(f))["questions"]:
            out[q["id"]] = json.dumps(q, ensure_ascii=False)
    return out


def extras(u, kind, terms):
    """字母页/Reading time 专用数据（letters.json、reading_time.json）的判定：
    返回 (词句全有学, 练习题数)。"""
    base = os.path.join(ASSETS, "learn/pep")
    if kind == "phonics":
        for pg in json.load(open(os.path.join(base, "letters.json")))["pages"]:
            if pg["unit"] == "Unit %d" % u:
                have = {l["upper"] + l["lower"] for l in pg["letters"]}
                return all(t in have for t in terms), len(pg.get("listenFirstSound", []))
    if kind == "reading":
        for ps in json.load(open(os.path.join(base, "reading_time.json")))["passages"]:
            if ps["unit"] == "Unit %d" % u:
                return bool(ps["sentences"]), len(ps.get("questions", []))
    return None


def main():
    units = []
    for u, (title, bq, parts) in U.items():
        L, Q = learn_texts(u), bank_texts(u)
        unit = json.load(open(os.path.join(ASSETS, "data/pep/unit%d.json" % u)))
        out_parts = []
        for part, ptitle, items in parts:
            pts = []
            for it in items:
                pid, name, pages, kind, terms = it[:5]
                ex_fields = dict(it[5]) if len(it) > 5 else {}
                study, prac = {}, {}
                Q_ALL = {}
                for t in terms:
                    s = [k for k, v in L.items() if hit(t, v)]
                    q = [k for k, v in Q.items() if hit(t, v)]
                    if s:
                        study[t] = s
                    Q_ALL[t] = q
                    if q:
                        prac[t] = q[:3]
                ex = extras(u, kind, terms) if kind in ("phonics", "reading") else None
                if kind == "phonics":
                    # 大小写字母：学在字母页，练习在页内 names（首次作答记 v1，见 recordPageItem）
                    pg = [x for x in json.load(open(os.path.join(ASSETS, "learn/pep/letters.json")))["pages"]
                          if x["unit"] == "Unit %d" % u][0]
                    have = {l["upper"] + l["lower"] for l in pg["letters"]}
                    for t in terms:
                        if t in have:
                            study[t] = [pg["pageId"]]
                    names = [q for q in pg.get("practice", []) if q["kind"] == "names"]
                    prac[terms[0]] = ["page:%s:names%d" % (pg["pageId"], i) for i in range(len(names))]
                    ex = (ex[0], len(names) + ex[1]) if ex else ex
                if kind == "reading" and ex:
                    ps = [x for x in json.load(open(os.path.join(ASSETS, "learn/pep/reading_time.json")))["passages"]
                          if x["unit"] == "Unit %d" % u]
                    if ps:
                        study[terms[0]] = [ps[0]["passageId"]]
                        prac[terms[0]] = ["page:%s:q%d" % (ps[0]["passageId"], i) for i in range(len(ps[0]["questions"]))]
                if kind in ("phonics-sound", "phonics-read"):
                    # 字母页（letters.json）：例词/小词在页上，练习在页内 practice（EN-T-830/832）
                    pg = [x for x in json.load(open(os.path.join(ASSETS, "learn/pep/letters.json")))["pages"]
                          if x["unit"] == "Unit %d" % u][0]
                    on_page = {w for l in pg["letters"] for w in l["words"]} | set(pg["readWords"])
                    want = "sounds" if kind == "phonics-sound" else "read"
                    qs = [q for q in pg.get("practice", []) if q["kind"] == want]
                    if want == "sounds":
                        qs = qs + pg["listenFirstSound"]
                    need = 2 if want == "sounds" else 5
                    for t in terms:
                        if t in on_page:
                            study[t] = [pg["pageId"]]
                    for i, q in enumerate(qs):  # 页内每题首答都记 v1，全部计入
                        prac.setdefault(terms[0], []).append("page:%s:%s%d" % (pg["pageId"], want, i))
                    ex = (all(t in on_page for t in terms), len(qs) if len(qs) >= need else 0)
                if ex:
                    ok = ex[0] and ex[1] >= 2
                else:
                    # 0085/0087 严格口径：每个词句各至少 1 处学，整点至少 2 道练
                    ok = len(study) == len(terms) and len(
                        {q for t in terms for q in Q_ALL.get(t, [])}) >= 2
                full_id = "en.g3a.u%02d.%s.%s" % (u, part.lower(), pid)
                pt = {
                    "id": full_id,
                    "name": name, "pages": pages, "kind": kind, "terms": terms,
                    "study": study, "practice": prac,
                    "status": "covered" if ok else "gap",
                }
                pt.update(ex_fields)
                if full_id in ACT_STUDY:
                    pt["study"] = {terms[0]: [ACT_STUDY[full_id]]}
                pt.update(MODS.get(full_id, {}))
                if full_id in ATTACH:
                    pt["attached"] = ATTACH[full_id]
                if full_id in VERIFY:
                    pt["verify"] = VERIFY[full_id]
                pts.append(pt)
            out_parts.append({"part": part, "title": ptitle, "points": pts})
        allterms = " | ".join(t for _, _, items in parts for it in items for t in it[4])
        extra = [w["en"] for w in unit["words"] if not hit(w["en"], allterms)]
        units.append({
            "unit": "Unit %d" % u, "title": title, "bigQuestion": bq,
            "startPage": 2 + 12 * (u - 1), "parts": out_parts,
            "productWordsNotInTextbookPoints": extra,
        })
    doc = {
        "edition": "pep", "volume": "g3a", "subject": "english", "task": "EN-T-327",
        "status": "checked：知识点、页码与词句对照教材文本逐课核对（docs/planning/textbook-alignment/english.md 第一节；课本页=PDF页−5）。"
                  "产品内容对照由 apps/english/tool/gen_kp_map.py 比对生成；status=gap 与 productWordsNotInTextbookPoints 为待补/待删缺口，"
                  "由 EN-T-329～335 处理，处理后重跑脚本。2026-12-30 按教材逐课复核（kp-review-english）改定：新增、改、挂注见各点 reviewChange/attached，图内文字待核处标 verify",
        "note": "只记知识点名称、字词、句型与页码，不含教材原文（0003/0012）。"
                "study=学页命中的课号；practice=题库命中的题号（每词最多 3 个）。",
        "units": units,
        "backMatter": [
            dict({"id": "en.g3a.back.%s" % i, "name": n, "pages": pg, "kind": k, "status": "registered"},
                 **({"reviewItems": REVISION_ITEMS, "reviewNote": "Revision 不引入新内容，不建新点；子操作挂到原点，用于单元复习与单元测试（%s）" % REV}
                    if i == "revision" else
                    {"verify": "待核：p91 字母表为图片页，图内容未核"} if i == "app6-alphabet" else {}))
            for i, n, pg, k in BACK
        ],
    }
    with open(OUT, "w") as f:
        json.dump(doc, f, ensure_ascii=False, indent=1)
        f.write("\n")
    total = sum(len(p["points"]) for x in units for p in x["parts"])
    gaps = [p["id"] for x in units for pt in x["parts"] for p in pt["points"] if p["status"] == "gap"]
    print("points", total, "gaps", len(gaps))
    for x in units:
        print(x["unit"], x["productWordsNotInTextbookPoints"])


if __name__ == "__main__":
    main()
