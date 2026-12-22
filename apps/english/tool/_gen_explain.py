import json
P = "english.g3.pep."


def L(lid, kps, mode, tmpl, what, why, show, demo=None, video=None, voice=None, note=None):
    d = {"lessonId": lid, "knowledgePoints": [P + k for k in kps], "mode": mode,
         "script": {"what": what, "why": why, "show": show}}
    if mode == "demo":
        d["demo"] = dict(demo)
        d["demo"]["template"] = tmpl
    if mode == "video":
        d["video"] = {"clipId": video, "fileName": video + ".mp4", "status": "placeholder", "durationSec": 45}
    if mode == "keep":
        d["keep"] = demo
    if mode == "demo" and video:
        d["reuseClip"] = video
    d["voiceText"] = voice or (what + why)
    if note:
        d["note"] = note
    return d


COLORS = ["red", "yellow", "green", "blue", "pink"]
ls = [
    L("u1-a", ["u01.k001", "u01.k002"], "demo", "drag_to_scene",
      "Hello 和 Hi 都是打招呼，Goodbye 和 Bye 是再见；问名字说 What's your name?，答 I'm ___.",
      "Hi 和 Bye 更轻松，对同学、朋友用；Hello 和 Goodbye 稍正式一点，见老师、长辈也合适。",
      "把角色拖到「教室门口」「放学路上」两个场景，句子随场景换成合适的问候；再把名牌拖进空格，拼出 I'm ___.",
      {"scenes": ["教室门口", "放学路上"], "draggables": ["同学", "老师", "名牌"],
       "sentenceSlots": ["Hello! / Hi!", "Goodbye! / Bye!", "I'm ___."], "fillFrom": "名牌"}),
    L("u1-b", ["u01.k003"], "video", "",
      "初次见面说 Nice to meet you.，对方回 Nice to meet you, too.",
      "第一次认识新朋友，说「很高兴认识你」是礼貌；对方回 too 表示「我也是」。",
      "同一个场景，早晨与晚上见同学，各说什么（片 V1）。", video="en-u1-b-greeting-scene",
      voice="早晨在校门口遇到新同学，笑着说 Nice to meet you。对方也笑着回答 Nice to meet you, too。"),
    L("u1-c", ["u01.k004"], "video", "",
      "smile、listen、help、share 是做好朋友的四件小事。",
      "微笑让人愿意靠近，认真听让人觉得被重视，帮助和分享让友谊更牢；四件事都是动作词。",
      "四个短镜头各演一件小事，每个镜头出一个单词（片 V3）。", video="en-u1-c-four-things",
      voice="微笑 smile，认真听 listen，伸手帮忙 help，把好东西分享 share。"),
    L("u2-a", ["u02.k001"], "demo", "drag_to_scene",
      "介绍家人用 This is my ___.，空里放 mum、dad、grandma、grandpa 等词。",
      "my 表示「我的」，所以介绍自己的家人要说 This is my…，不能漏掉 my。",
      "家谱里点一位家人，称呼词弹出，句子联动成 This is my ___.",
      {"scenes": ["家谱"], "draggables": ["家人头像"], "sentenceSlots": ["This is my ___."], "fillFrom": "家人头像"}),
    L("u2-b", ["u02.k002", "u02.k003", "u02.k004"], "demo", "drag_to_scene",
      "问是不是某人：Is this/that your ___?，回答 Yes, it is. 或 No, it's my ___.（初次见面问候复用 U1 片 V1）",
      "问句里 Is 提到最前面表示在问；this 指近处、that 指远处；答 Yes, it is. 或 No, it's my ___.，说清是谁。",
      "指着照片问 Is this your sister?，点 Yes 或 No，句子联动并读出整句。",
      {"scenes": ["相册"], "draggables": ["照片", "Yes", "No"],
       "sentenceSlots": ["Is this/that your ___?", "Yes, it is.", "No, it's my ___."], "fillFrom": "照片"},
      video="en-u1-b-greeting-scene", note="k002 初次见面问候复用 U1 片 V1（reuseClip）"),
    L("u2-c", ["u02.k005"], "demo", "drag_to_scene",
      "说自己有哪些亲人：I have a ___.",
      "have 表示「有」，I have 后面放自己拥有的人或物。",
      "家谱里点亮亲人，每点亮一位，句子生成 I have a ___.",
      {"scenes": ["家谱"], "draggables": ["家人头像"], "sentenceSlots": ["I have a ___."], "fillFrom": "家人头像"}),
    L("u3-a", ["u03.k003", "u03.k004"], "video", "",
      "问有没有宠物：Do you have a pet?，回答 Yes, I do. 或 No, I don't.",
      "问句开头 Do 对应答句里的 do；有说 Yes, I do.，没有说 No, I don't.",
      "朋友家门口问答有没有宠物的短故事（片 V2）。", video="en-u3-a-pet-question",
      voice="在朋友家门口，小朋友问 Do you have a pet? 朋友笑着回答 Yes, I do."),
    L("u3-b", ["u03.k001", "u03.k002"], "demo", "sort_baskets",
      "问是什么动物：What's this? It's a / an ___.；元音开头的词前用 an。",
      "an 后面的词以元音音（a e i o u 的读音）开头，a 和 an 连起来读更顺；apple 读起来以元音音开头，所以是 an apple。",
      "把动物或物品词拖进 a 篮或 an 篮，放进去时听 a / an 加词的连读差别。",
      {"baskets": [{"label": "a", "hint": "后面是辅音音"}, {"label": "an", "hint": "后面是元音音"}],
       "items": [{"word": "apple", "basket": "an"}, {"word": "elephant", "basket": "an"},
                 {"word": "orange", "basket": "an"}, {"word": "cat", "basket": "a"},
                 {"word": "dog", "basket": "a"}, {"word": "bear", "basket": "a"}],
       "audioHint": "连读"},
      note="样板：新课只换 items 与 baskets"),
    L("u3-c", ["u03.k005"], "keep", "",
      "说喜欢或拥有的动物：I like ___. / I have a ___.",
      "like 表示「喜欢」，have 表示「有」，说话先想清是喜欢还是拥有。",
      "保留文字讲解，加词图标点读。",
      {"addOn": "word_icon_tap_to_hear", "template": "无（点读）"}),
    L("u4-a", ["u04.k001", "u04.k002"], "demo", "drag_to_scene",
      "看植物说 Look at the ___.，说喜欢的植物用 I like the ___.",
      "Look at 是「看」，让别人把目光放到某样东西上；like 说出自己的喜好。",
      "点植物听 Look at the…，再点喜欢的植物，句子联动成 I like the ___.",
      {"scenes": ["花园"], "draggables": ["植物"],
       "sentenceSlots": ["Look at the ___.", "I like the ___."], "fillFrom": "植物"}),
    L("u4-b", ["u04.k003"], "demo", "compare_toggle",
      "说植物高矮：It's tall. / It's short.",
      "tall 和 short 是一对反义词，高矮是和参照线比出来的。",
      "拖动植物长高，超过参照线切换成 tall，低于线是 short。",
      {"control": "植物高度滑块", "threshold": "参照线", "states": ["tall", "short"],
       "sentences": ["It's tall.", "It's short."]}),
    L("u4-c", ["u04.k004"], "demo", "palette_pick",
      "说植物颜色：It's green / red / yellow.",
      "颜色词放在 It's 后面，说的是这样东西现在的样子。",
      "给植物上色，上色同时出句子 It's ___.",
      {"control": "调色盘", "options": ["green", "red", "yellow"], "sentence": "It's ___.", "linkedObject": "植物"}),
    L("u5-a", ["u05.k001", "u05.k002"], "demo", "palette_pick",
      "问颜色：What colour is it?，回答 It's ___.",
      "colour 是「颜色」，What colour 问「什么颜色」，答句直接用 It's 加颜色词；两种颜色混在一起用 make，如 Red and blue make purple.",
      "调色盘点选一种颜色，物体变色，同时出问句与答句。",
      {"control": "调色盘", "options": COLORS, "sentence": "What colour is it? It's ___.", "linkedObject": "气球"}),
    L("u5-b", ["u05.k003"], "demo", "palette_pick",
      "说喜欢的颜色：What colours do you like? I like red and pink.",
      "like 后面直接放颜色词，喜欢几种颜色就用 and 连起来，说的是自己的喜好，不是物体的颜色。",
      "点选颜色，物体变色，句子出 What colours do you like? I like ___ and ___.，对比 It's ___. 的差别。",
      {"control": "调色盘", "options": COLORS, "sentence": "What colours do you like? I like ___ and ___.", "linkedObject": "气球"}),
    L("u5-c", ["u05.k001", "u05.k002", "u05.k003"], "demo", "palette_pick",
      "颜色小结：What colour is it? It's ___. I like ___.",
      "先问再答再说喜欢：被问颜色用 It's ___.，说自己喜欢用 I like ___.",
      "点选颜色，句子联动成 What colour is it? It's ___. I like ___.",
      {"control": "调色盘", "options": COLORS, "sentence": "What colour is it? It's ___. I like ___.", "linkedObject": "物体"}),
    L("u6-a", ["u06.k003", "u06.k004"], "demo", "stepper",
      "按顺序数数：one 到 ten。",
      "数字有固定顺序，一个接一个，每多一个就往后走一格。",
      "数轴上依次点亮 one 到 ten，每点一格读一个数字单词。",
      {"steps": ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"], "axis": "数轴"}),
    L("u6-b", ["u06.k001", "u06.k002"], "demo", "stepper",
      "问数量：How many ___?，说数量：数字词加物体。",
      "How many 问的是「多少个」，答案就是数出来的数字词加物体。",
      "点物体计数，数一个读一个，数完句子联动 How many ___?",
      {"steps": ["数物体"], "objects": "可数物体", "sentence": "How many ___?"}),
    L("u6-c", ["u06.k001", "u06.k002", "u06.k003"], "demo", "stepper",
      "先问 How many?，再数数回答。",
      "先问后数，答案才有依据；数到最后一个，就是总数。",
      "复习演示：先点问句，再依次点物体，最后得出答案。",
      {"steps": ["问", "数", "答"], "objects": "可数物体", "sentence": "How many ___?"}),
]
# ---- 转成共通 S-63-c 格式（packages/shared/lib/explain）：模板只用 step_through / compare ----
TITLES = {"u1-a": "打招呼、道别与问名字", "u1-b": "初次见面问候", "u1-c": "做好朋友的四件小事",
          "u2-a": "介绍家人", "u2-b": "问是不是某位家人并回答", "u2-c": "说自己有哪些亲人",
          "u3-a": "宠物问答", "u3-b": "a 与 an", "u3-c": "说喜欢或拥有的动物",
          "u4-a": "看植物与说喜欢的植物", "u4-b": "植物高矮", "u4-c": "植物颜色",
          "u5-a": "问颜色与说颜色", "u5-b": "说喜欢的颜色", "u5-c": "看颜色",
          "u6-a": "按顺序数数", "u6-b": "问数量与说数量", "u6-c": "先问再数"}


def steps_of(d):
    show = d["script"]["show"]
    dm = d["demo"]
    if "sentenceSlots" in dm:
        return [{"title": "拖一拖", "text": show}, {"title": "句子联动", "text": "  ".join(dm["sentenceSlots"])}]
    if "options" in dm:
        return [{"title": "点选", "text": show},
                {"title": "句子联动", "text": dm["sentence"] + "（可选：" + " / ".join(dm["options"]) + "）"}]
    st = dm["steps"]
    if len(st) > 3:
        return [{"title": "第 %d 步" % (i + 1), "text": w} for i, w in enumerate(st)]
    return [{"title": t, "text": show if i == 0 else dm.get("sentence", t)} for i, t in enumerate(st)]


def shared(d):
    lid = d["lessonId"]
    o = {"lessonId": lid, "title": TITLES[lid], "knowledgePoints": d["knowledgePoints"],
         "script": {"what": d["script"]["what"], "why": d["script"]["why"], "demo": d["script"]["show"]}}
    if d["mode"] == "video":
        v = d["video"]
        o["clips"] = [{"id": v["clipId"], "lessonId": lid, "scriptPath": "learn/%s.script.md" % v["clipId"],
                       "videoPath": "", "durationSec": 45, "captions": [d["voiceText"]]}]
    if d.get("reuseClip"):
        o["reuseClipId"] = d["reuseClip"]
    if d["mode"] == "keep":
        o["keep"] = d["keep"]
    if d["mode"] == "demo":
        t, dm = d["demo"]["template"], d["demo"]
        if t == "compare_toggle":
            tpl, data = "compare", {"a": {"label": "tall", "text": dm["sentences"][0] + " 超过参照线"},
                                    "b": {"label": "short", "text": dm["sentences"][1] + " 低于参照线"}}
        elif t == "sort_baskets":
            by = {"a": [], "an": []}
            for it in dm["items"]:
                by[it["basket"]].append(it["word"])
            tpl, data = "compare", {"a": {"label": "a 篮（后面是辅音音）", "text": "a " + "、a ".join(by["a"])},
                                    "b": {"label": "an 篮（后面是元音音）", "text": "an " + "、an ".join(by["an"])}}
        else:
            tpl, data = "step_through", {"steps": steps_of(d)}
        o["demo"] = {"template": tpl, "data": data}
        o["sourceTemplate"] = t
    return o


out = {"schema": 1, "subject": "english", "edition": "pep", "volume": "g3a", "task": "EN-T-317",
       "source": "依据 apps/english/docs/round2/assessment.md §3；只写提要与句型，不含课本原文（0003/0012）；无学生数据",
       "authored_by": "ai", "lessons": [shared(d) for d in ls]}
json.dump(out, open("assets/data/pep/explain_manifest.json", "w"), ensure_ascii=False, indent=1)
print(len(ls))
