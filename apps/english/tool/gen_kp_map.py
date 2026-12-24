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
            ("listen-do-cmds", "Listen and do 其余指令（眼、耳、口、手臂）", "p5", "sentence",
             ["Look into my eyes", "Point to your ear", "Point to your mouth", "Wave your arm"]),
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
            ("family-words-b", "uncle、aunt、cousin、baby sister、brother", "p20", "word",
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
            ("wild-words", "panda、red panda、monkey、tiger、elephant、lion、fox、zoo、Miss White", "p31-32", "word",
             ["panda", "red panda", "monkey", "tiger", "elephant", "lion", "fox", "zoo", "Miss White"]),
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
             ["sun", "water", "tree", "flower", "grass", "garden", "plant", "school", "new", "them"]),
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
            ("colour-words-b", "pink、orange、red、white、black、colour、draw、some", "p55-56", "word",
             ["pink", "orange", "red", "white", "black", "colour", "draw", "some"]),
            ("listen-do", "Listen and do：Black, black, sit down 类动作指令", "p56", "sentence",
             ["sit down"]),
            ("start-to-read", "Start to read：颜色含义与混色", "p57", "reading",
             ["No!", "Go!", "Be careful"]),
        ]),
        ("C", "Project 与 Self-check", [
            ("project-self", "Project 颜色翻翻书与 Self-check", "p58-59", "project", ["翻翻书", "Self-check"]),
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
            ("numbers-6-10", "six、seven、eight、nine、ten", "p68", "word",
             ["six", "seven", "eight", "nine", "ten"]),
            ("chant-body", "Listen and chant：数身体部位与动物腿数", "p68", "sentence",
             ["Listen and chant", "legs", "bee", "wings", "eyes", "toes"]),
            ("odd-even", "odd / even 单双数分组", "p69", "word", ["odd", "even"]),
            ("start-to-read", "Start to read：o'clock、Happy birthday、cut、eat、cake", "p69", "word",
             ["o'clock", "Happy birthday", "cut", "eat", "cake"]),
        ]),
        ("C", "Project 与 Self-check", [
            ("project-self", "Project 生日卡与 Self-check", "p70-71", "project", ["生日卡", "Self-check"]),
        ]),
        ("R", "Reading time", [
            ("reading", "Reading time", "p72-73", "reading", ["Reading time"]),
        ]),
    ]),
}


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
            for pid, name, pages, kind, terms in items:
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
                if ex:
                    ok = ex[0] and ex[1] >= 2
                else:
                    # 0085/0087 严格口径：每个词句各至少 1 处学，整点至少 2 道练
                    ok = len(study) == len(terms) and len(
                        {q for t in terms for q in Q_ALL.get(t, [])}) >= 2
                pts.append({
                    "id": "en.g3a.u%02d.%s.%s" % (u, part.lower(), pid),
                    "name": name, "pages": pages, "kind": kind, "terms": terms,
                    "study": study, "practice": prac,
                    "status": "covered" if ok else "gap",
                })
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
                  "由 EN-T-329～335 处理，处理后重跑脚本",
        "note": "只记知识点名称、字词、句型与页码，不含教材原文（0003/0012）。"
                "study=学页命中的课号；practice=题库命中的题号（每词最多 3 个）。",
        "units": units,
        "backMatter": [
            {"id": "en.g3a.back.%s" % i, "name": n, "pages": pg, "kind": k, "status": "registered"}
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
