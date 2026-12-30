# 英语（PEP 三年级上册）「每课做完一遍是否掌握」审计（2026-12-30，只读）

依据：`docs/planning/mastery-audit/standard.md`（v2：知识点分 A/B/C 类，M1–M6、绿黄红、证据等级）、决定 0081/0085、`docs/data/english-pep-g3a-lesson-kp-map.json`、`docs/planning/textbook-alignment/recount-5-2026-12-24/english.md`、`apps/english/` 当前代码。

## 0. 范围、方法与证据等级（先看这里）

- **「课」的口径**：app 里一个单元分 Lesson 1/2/3，对应教材 A / B / C（C = Project 与 Self-check），共 18 课（`assets/data/pep/unitN.json` 的 `lessons`）。kp-map 里的 Letters and sounds、Reading time 不在三课里，走单元页「字母与阅读」按钮（`PepExtrasPage`），本报告每单元另列一行；Revision 与附录走册首页「全书复习与附录」，另列一行。kp-map 共 63 个点：语音 6、Reading time 6、U5 B 的 Start to read（阅读类）1，其余 50 个点在 18 课里。
- **学生实际走的默认路径（代码追踪）**：单元列表 → 课列表 → 课卡主按钮「下一步：学」（先 `ExplainPage` 讲解（有脚本时），再 `LearnFlowPage`，以「本课要点」卡结束）→「下一步：练一练」（`LessonPracticePage`，依次玩 3–4 关，每关一页结算）。「玩 · xx」小游戏、课本小活动、各步骤按钮都收在「更多玩法」里，不在主路径上。`lesson_play.json` 的 `stepGames` 把认读→词卡拖拼、听选→点词成句（第 1 课合并进词卡拖拼）、补全对话→对话摆演、本课小测→消除配对。因此 **题库 `question_bank/*.json`（choose 每单元 21–37 题，另有 listen_choose、complete_dialogue、judge_passage、transform）并不在默认路径上**：它们只在被游戏顶替掉的「步骤页」、单元验收、入门诊断、首个据点、复习中心里出现。kp-map 的 `practice` 字段（题号）统计的正是这批题，所以 kp-map 的「covered」不能当作「默认路径练到」。
- **每个点练了几次（数据推断）**：写脚本（`/tmp/sim.py`、`/tmp/sim3.py`，未入库）按代码里的按课过滤规则（`scopeByLesson`：本课在前、前面课补）重现默认路径「第一局」会出现的内容：词卡拖拼取本课词（≤12，每词 1 次）；点词成句取 5 句；对话摆演取 3 个场景；消除配对取本课词对；再用字符串匹配统计每个点的词/句在这些内容里出现几次。这是**估计**：匹配可能漏（词形变化）也可能多（同一句顺带出现的词）；每局有种子打乱，换种子会换到同课池里的其他内容；点「再来一组」会换内容。因此全文凡写「首轮出现 n 次」均属**数据推断**，不是实测。
- **实测**：本环境没有 flutter（`/tmp/flutter` 不存在，`which flutter dart` 为空），**没有运行任何测试或应用，没有实测项**。所有「会走到/不会走到」的结论为**代码追踪**；所有「数量」为**数据推断**。未核对：音频内容与插画正确性、界面实际渲染、各游戏的真实手感（`unit1_scripted_playtest_test.dart` 等测试存在，未运行）。
- 标准里 M2、M3 要求「每点 ≥5 道识别 + ≥5 道应用」。默认路径里每个点首轮出现次数（识别+应用合计）最多 6 次、多数 0–3 次，**按标准 18 课全部判红**。为便于排先后，红再分两档：**红-重**＝至少一个点学页缺（M1 缺）或首轮平均出现不足 1 次；**红-中**＝每个点都学到、都出现过，但远不到 5+5。

## 1. 一页总表

绿/黄/红：**v2 重判 绿 0、黄 0、红 18（旧 v1 同为 0/0/18，分红-重 15、红-中 3，见「旧判」列）**（红-重 15、红-中 3；另有字母与阅读 6 行、Revision 与附录 1 行，不计入 18 课，按标准同样判红）。

「首轮出现」＝默认路径第一局里该点的词/句出现的游戏项次数（每点取各词/句平均，括号为最少–最多），数据推断。

| 课 | 知识点数（不含语音与阅读） | 旧判（v1） | v2 判 | 每课默认路径首轮题量（项） | 估计时长 | 主要缺口 | 证据等级 |
|---|---|---|---|---|---|---|---|
| U1-A How do we greet friends? | 6 | 红-重 | 红（M2/M3 不足、缺 M5/M6） | 23（预算内） | 约 5.8 分钟 | Listen and do 两个点（应答词；眼、耳、口、手臂指令）首轮 0–1 次；身体词每词仅 1–2 次；其余点 2–5 次；无 M4/M5/M6 | 代码追踪 + 数据推断 |
| U1-B How can we be a good friend? | 3 | 红-中 | 红（M2/M3 不足、首轮超 36 题、缺 M5/M6） | 50（超预算） | 约 12.5 分钟 | Oh no!/It's OK/We can share/Thank you 首轮约 2 次，点词成句本课无句（We can share 被标到第 3 课）；动作词每词 1 次 | 代码追踪 + 数据推断 |
| U1-C Project/Self-check | 1 | 红-重 | 红（M2/M3 不足、M1 缺、首轮超 36 题、缺 M5/M6） | 51（超预算） | 约 12.7 分钟 | Project 点首轮 0 次练习；学页有项目屏，无可练的题 | 代码追踪 + 数据推断 |
| U2-A Who lives with you? | 3 | 红-重 | 红（M2/M3 不足、M1 缺、缺 M5/M6） | 24（预算内） | 约 6.8 分钟 | chant（How do you do?/How are you?）学页在第 3 课，本课练习 0 次；家人词每词约 2 次；This is my 句型 3–8 次 | 代码追踪 + 数据推断 |
| U2-B How are families different? | 4 | 红-重 | 红（M2/M3 不足、首轮超 36 题、缺 M5/M6） | 51（超预算） | 约 12.7 分钟 | I have a/an 首轮 0 次；Start to read（big/small family 等）0–1 次；cousin 0 次 | 代码追踪 + 数据推断 |
| U2-C Project/Self-check | 1 | 红-重 | 红（M2/M3 不足、M1 缺、首轮超 36 题、缺 M5/M6） | 51（超预算） | 约 12.7 分钟 | Project 点 0 次练习；消除配对第 3 课本课 0 个词对（全是前面课的词） | 代码追踪 + 数据推断 |
| U3-A What pets do you know? | 4 | 红-重 | 红（M2/M3 不足、M1 缺、缺 M5/M6） | 21（预算内） | 约 5.2 分钟 | Listen and do 的 sleep/sing/hop/swim 学页脚本里没有（M1 缺），仅在「更多玩法」的课本小活动里出现且「不要求掌握」；宠物对话 5 句首轮平均 0.6 次 | 代码追踪 + 数据推断 |
| U3-B What wild animals do you know? | 4 | 红-重 | 红（M2/M3 不足、首轮超 36 题、缺 M5/M6） | 41（超预算） | 约 11.4 分钟 | 本课 14 个词而词卡拖拼一局最多 12 个，至少 2 个词首轮可能 0 次；动物园对话、Start to read（giraffe/tall/fast 等）平均 <1 次 | 代码追踪 + 数据推断 |
| U3-C Project/Self-check | 1 | 红-重 | 红（M2/M3 不足、M1 缺、首轮超 36 题、缺 M5/M6） | 42（超预算） | 约 11.7 分钟 | Project 点 0 次练习 | 代码追踪 + 数据推断 |
| U4-A What do we get from plants? | 2 | 红-中 | 红（M2/M3 不足、缺 M5/M6） | 20（预算内） | 约 4.8 分钟 | Do you like…? 的否定回答 No, I don't 首轮出现不稳（0–5 次）；水果词每词约 2 次 | 代码追踪 + 数据推断 |
| U4-B How can we help plants? | 4 | 红-重 | 红（M2/M3 不足、首轮超 36 题、缺 M5/M6） | 41（超预算） | 约 11.4 分钟 | The school gardens need help. 首轮 0 次；Start to read（Plants can give us many things）0 次；植物词 1–5 次 | 代码追踪 + 数据推断 |
| U4-C Project/Self-check | 1 | 红-重 | 红（M2/M3 不足、M1 缺、首轮超 36 题、缺 M5/M6） | 40（超预算） | 约 11.2 分钟 | Project 点 0 次练习 | 代码追踪 + 数据推断 |
| U5-A What colours do you see? | 3 | 红-重 | 红（M2/M3 不足、M1 缺、缺 M5/M6） | 25（预算内） | 约 7.2 分钟 | What colour is it? It's ___ 首轮平均 0.7 次，It's orange 学页脚本无（仅词卡）；混色句 1 次；颜色词 1–5 次 | 代码追踪 + 数据推断 |
| U5-B How do colours help us? | 3（另 1 个阅读点） | 红-重 | 红（M2/M3 不足、M1 缺、首轮超 36 题、缺 M5/M6） | 40（超预算） | 约 11.2 分钟 | Listen and do（Black, black, sit down）0 次，学页在第 3 课；颜色词 1–6 次 | 代码追踪 + 数据推断 |
| U5-C Project/Self-check | 1 | 红-重 | 红（M2/M3 不足、M1 缺、首轮超 36 题、缺 M5/M6） | 39（超预算） | 约 10.9 分钟 | Project 点 0 次练习 | 代码追踪 + 数据推断 |
| U6-A When do we use numbers? | 2 | 红-中 | 红（M2/M3 不足、缺 M5/M6） | 21（预算内） | 约 5.2 分钟 | How old are you? 的 Me too. 首轮 0 次；数字 1–5 每词约 2–6 次 | 代码追踪 + 数据推断 |
| U6-B How useful are numbers? | 6 | 红-重 | 红（M2/M3 不足、M1 缺、首轮超 36 题、缺 M5/M6） | 39（超预算） | 约 10.9 分钟 | Listen and chant（数身体与腿数）与 odd/even 学页脚本里没有（M1 缺），只在「更多玩法」的小活动里（不要求掌握），首轮 0 次；How many 首轮 2 次 | 代码追踪 + 数据推断 |
| U6-C Project/Self-check | 1 | 红-重 | 红（M2/M3 不足、M1 缺、首轮超 36 题、缺 M5/M6） | 49（超预算） | 约 12.2 分钟 | Project 点 0 次练习 | 代码追踪 + 数据推断 |
| U1–U6 字母与阅读（6 行） | 语音 6 + 阅读 6 | 红 | 红（M2/M3 不足、默认路径走不到、缺 M5/M6） | 每单元 6 项（字母首音 4 + 阅读 2） | 约 2 分钟（估） | 不在主按钮路径（要手点「字母与阅读」）；每单元字母首音题 4 道（每字母 1 题）、阅读题 2 道；字母书写数据（`writing`）界面没用到；不记星、不进复习 | 代码追踪 + 数据推断 |
| Revision 与附录 | kp-map 登记 7 项 | 红 | 红（M2/M3 不足、默认路径走不到、缺 M5/M6） | — | — | 在册首页按钮里，不在课路径；有练习但不计星、不进复习 | 代码追踪（仅核入口与性质） |

注：知识点按 kp-map 所在 part（A/B/C）归课；少数点的学页放在别的课（U2 chant、U5 Listen and do、U6 Start to read 在第 3 课学页，U1 introduce 在第 2 课），表里按学页位置核对 M1、按 kp-map 归属计课，缺口栏已写明。Project 点的学页确有项目屏与小检查（M1 部分满足），但没有练习。

## 1A. v2 标准重判（2026-12-30，对照 standard v2）

**重判结果：绿 0、黄 0、红 18**（旧 v1：绿 0、黄 0、红 18，其中红-重 15、红-中 3；总数不变，红的理由变了：v2 里 U1-B、U4-A、U6-A 仍因 M2/M3 与缺 M5/M6 红）。

分类（按 kp-map 的 kind）：A 类 = 句型（kind=sentence），B 类 = 单词与语音（kind=word、phonics），C 类 = Project、Reading time。判 M2/M3 的代理口径（数据推断）：A 类首轮出现 ≥6 项（M2 ≥3 + M3 ≥3）；B 类每词 ≥2 项；C 类 ≥1 项。结果：
- A 类全部不满足（最高 U2-A This is my 平均 5.5 项，仍差；Listen and do、I have、chant 等为 0）。
- B 类满足 M2 的只有 U1-B Start to read、U2-A 家人词 A、U3-A 宠物词、U4-A 水果词、U6-A 数字 1–5；其余有词 1 次或 0 次。
- C 类（Project）0 项，全红。
- M5 缺（全科，见第 3 节）、M6 缺（第 3 节），M4 无专门保证。v2 对 M5 备用题池的要求（A≥2、B≥1）：现有游戏没有备用题池，同样不满足。

**首轮题量与时长（数据推断；证据等级：代码追踪 + 数据推断）**：
- 口径：第 1 课 3 关（词卡拖拼 + 对话摆演 + 消除配对），第 2、3 课 4 关（再加点词成句）。词卡拖拼取本课词补前面课的词至 12（每词 1 项）；点词成句 5 项；对话摆演 3 个场景的步数；消除配对按 4/6/8/10 对逐关累加（池 ≥10 对共 28 对）。
- 时长用每项经验秒数估算：词卡拖拼 25 秒、点词成句 30 秒、对话摆演一步 15 秒、配对一对 8 秒。这些秒数是估计，不是实测，误差可能 ±40%。
- 预算：≤36 项、≤15 分钟。**超预算的课 12 个：U1-B、U1-C、U2-B、U2-C、U3-B、U3-C、U4-B、U4-C、U5-B、U5-C、U6-B（39，仅 3 项超）、U6-C。** 最大的是 U1-C、U2-B、U2-C（51 项）、U1-B（50）、U6-C（49）。时长估算全部 ≤15 分钟，但项数超 36；按「项」口径判超。第 1 课（A）均在预算内。
- 原因：第 2、3 课的词卡拖拼固定补满 12 个词、消除配对从前面课补到 18–28 对，里面大半是**已学过的前面课内容**，不是本课新点。

**减量办法（不加题）**：
1. 词卡拖拼第 2、3 课只取本课新词，前面课词最多补 3 个复习（不再补满 12）。
2. 消除配对本课 4–6 对为主，前面课词对最多补 4 对，逐关 4/6/8 封顶（不出 10 对关）。
3. 点词成句保持 5 项，同时让其中句子覆盖本课 A 类句型（一题多点）。
4. 对话摆演把步骤同时记到各句型点上（一步考多个点）。
5. 同点连续答对 3 次，本轮后面不再出该点，次日复习补作答次数。
6. 以上调整后第 2、3 课约 24–30 项，分 3 关各约 5 分钟。减量后须重算 M2/M3，避免把已不足的点再压低；减量与补缺（M5 备用题池、零出现点）要一起设计。

## 2. 每课缺口明细

每条写：知识点 — 缺哪项 — 建议补什么。统一原则：**讲清楚、练到位，不堆题，不超纲，不抄课本原文**；一组约 5 分钟，同题型不连续超过 3 题（0081 第 7、8 条）。按标准「练到位」是每点识别 5 + 应用 5，但**先调整现有游戏池的分布，能不新增就不新增**（standard 第二节补充约束）。

每课共同缺的（不在每条里重复）：**M4**（没有专门的新情境迁移题；对话摆演场景是自编的，对句型点算部分迁移，数据推断，无标注无法确认每点都有）、**M5**（见第 3 节）、**M6**（见第 3 节）。

### U1-A（6 点）
- 打招呼 Hello/Hi（首轮 4–6 次）、初次见面 Nice to meet you（2 次）、说名字（Hi/I'm 约 4 次，My name is 1 次）：M1 有；M2/M3 次数偏少，只有点词成句与对话摆演在练。建议：不加题，把对话摆演第 1 课场景里补一步 Nice to meet you 的回应（现有 3 个场景里没有，数据推断）。
- 身体部位词 ear/eye/mouth/hand/arm：M1 有；每词首轮 1–2 次（词卡拖拼 1 次 + 消除配对）。**没有「听—看—说」中的「说」**（默认路径无跟读环节，见第 3 节第 6 条）。建议：每词补一道「看图/听音选词」识别（与词卡拖拼不同题型）。
- Listen and do 应答词与其余指令（眼、耳、口、手臂）：**首轮 0–1 次**（点词成句只放问候句，对话摆演无指令场景）。另 recount-5 Q3 指出学页写成「别人会回应 Listen!」与教材「每条指令配一个要说的词」不一致，当前学页脚本已改为按指令对应（`unit1.json` u1-a 第 5 屏），但练习仍未跟上。建议：对话摆演加 1 个「听指令做动作并回应」场景（2–3 步），不新增游戏。

### U1-B（3 点）
- Oh no!/It's OK./We can share./Thank you.：M1 有；点词成句本课 0 句，课内只会重放第 1 课句子（`sentence_tap.json` 把 We can share. 标到第 3 课）。建议：把相关句的 `lesson` 标注改到第 2 课（只改标注，不增句）。
- 动作词 smile/listen/help/share：每词首轮 1 次；`match_clear.json` 把这 4 词标在第 3 课。建议：标注回第 2 课，并加一道换感官（听音选图）的题。
- Start to read（say、friend、good）：2 次，M2/M3 不足；随动作词一并调整。

### U1-C（1 点）
- Project 交友思维导图与 Self-check：学页有项目屏与 2 道小检查；练习 0 次。建议：Self-check 按教材自评项各出 1 道「我能做到吗」式自评 + 回顾本单元核心句（从前两课句型抽，换说法），共 5 题内。

### U2-A（3 点）
- chant How do you do?/How are you?：M1 在第 3 课脚本，不在本课；首轮 0 次。建议：学页补进本课（或本课指向它），对话摆演加 1 步问候回应。
- 家人词 grandma/grandpa/mum/dad/sister（10 词）：每词约 2 次。
- This is my ___ / Nice to meet you：相对最好（首轮 3–8 次）；仍缺 M5。
- 消除配对：U2 第 1 课 8 对，第 2 课 5 对，第 3 课 0 对。

### U2-B（4 点）
- I have a/an ___.：首轮 0 次（点词成句、对话摆演都没有该句式）。建议：补 1–2 句 I have… 的标注与一个「说自己有什么」的对话步。
- cousin：首轮 0 次；uncle/aunt/brother/baby sister 3–5 次。建议：对话摆演补 1 步 cousin 回应（学页小检查已有，练习无）。
- Start to read（big/small family、They love each other）：0–1 次。
- Is this/that your ___?：2–3 次。

### U2-C（1 点）
- Project 家庭树与 Self-check：同 U1-C，0 次练习。

### U3-A（4 点）
- Listen and do（run/sleep/sing/hop/swim）：**学页脚本里没有 sleep、sing、hop、swim（M1 缺）**；练习只在「更多玩法」的听做小活动里（`textbook_activities.json`，注明「不要求掌握」）。建议：学页补 1 屏讲动作词，并把 3–5 道听指令题（已有数据）放进练一练。
- 宠物对话 Good morning!/Come in./I like your dog./Do you have a pet?：首轮各句 0–1 次。建议：对话摆演第 1 课场景多放 Do you have a pet? 的问答。
- 宠物词 pet/dog/cat/fish/bird/rabbit：每词 2–4 次，较好。I like ___.：1 次。

### U3-B（4 点）
- 野生动物词：**本课词表共 14 个，词卡拖拼一局最多 12 个**（`wordDragItemsFromUnit` 的 count=12），首轮会漏 2 个以上（随种子）。建议：按本课词数分两局各约 7 词，不超 5 分钟。
- 动物园对话 Let's go to the zoo!/What's this?/What's that?/It's cute!：首轮平均 0.5 次。建议：对话摆演补 1 个「指着问 What's this/that」的步。
- It's a/an ___.：首轮 1–6 次；缺 a/an 辨析的专项应用题。
- Start to read（giraffe/tall/fast/big/small）：0–1 次。

### U3-C（1 点）
- Project 动物图画书与 Self-check：0 次练习。

### U4-A（2 点）
- Do you like ___? Yes, I do./No, I don't.：首轮 0–5 次不均衡（问句多、No, I don't. 少）。建议：对话摆演里否定回答的步骤各补 1 个。
- 水果词（apples、bananas、grapes、oranges、farm、air）：每词约 2 次。

### U4-B（4 点）
- The school gardens need help.：首轮 0 次（recount-5 Q1 说 explain_manifest 未接，本次未见变化）；How can we help?/We can water the flowers. 1–2 次。
- 植物词（10 个）：1–5 次，trees/grass/garden/plant 偏少。
- Plants need air, water and sun.：3 次，较好。
- Start to read（Plants can give us many things）：0 次。

### U4-C（1 点）
- Project 纸花园与 Self-check：0 次练习。

### U5-A（3 点）
- What colour is it? It's ___.：首轮平均 0.7 次；It's orange 学页脚本没有（仅词卡）。建议：对话摆演里放「看颜色回答」2 步，学页补 It's orange。
- 混色 Red and blue make purple.：学页有，首轮 1 次。建议：补 2–3 道「A + B = ?」应用（可复用小活动的拖拽形式）。
- 颜色词（8 个）：green/blue 4–5 次，其余 1 次。

### U5-B（3 点 + 1 阅读点）
- Listen and do（Black, black, sit down）：0 次，学页在第 3 课脚本。
- What colours do you like? I like red and pink.：2 次。
- 颜色词 B（pink/orange/red/white/black/colour/draw/some）：1–6 次。
- Start to read（颜色含义与混色）：由阅读行承接。

### U5-C（1 点）
- Project 颜色书与 Self-check：0 次练习。

### U6-A（2 点）
- How old are you? I'm five years old. Me too.：首轮 0–4 次，Me too 0 次。
- 数字 1–5：每词 2–6 次，较好。

### U6-B（6 点，缺口最多）
- Listen and chant（数身体、动物腿数）：**学页脚本没有 legs、bee、wings、eyes、toes（M1 缺）**；练习仅在「更多玩法」的「数一数」活动里（不要求掌握）。recount-5 Q2 还指出产品歌谣内容与教材不对应，本次未见变化。建议：先对齐教材内容再补学屏，把「数一数」3–5 题并入练一练。
- odd / even：学页脚本没有（M1 缺）；练习只在「单数与双数」活动里（不要求掌握）。建议：学页加 1 屏用数字排队演示单双，练一练里放 3–5 题分组，不超出教材范围。
- How many ___?：首轮 2 次；I have ten yuan/That's ten yuan, please./Here you are.：1–6 次；数字 6–10：1–6 次；Start to read（o'clock、Happy birthday、cut、eat、cake）：学页在第 3 课脚本，首轮 1–6 次。
- 本课对话摆演场景多为 1 步（应用步数偏少）。

### U6-C（1 点）
- Project 生日卡与 Self-check：0 次练习。第 3 课对话摆演只有 1 个 1 步场景。

### 字母与阅读（每单元 1 行，U1–U6）
- Letters and sounds：M1 有（字母卡、拼读小词、可点听）；M2 每单元首音题 4 道（每字母 1 题，不足 5）；M3 无应用（拼读小词只展示，不出题）；`writing` 字段没有界面使用；无 M4/M5（答错只提示「再试一次」，不回到字母卡）；M6 不记星不进复习。入口不在主按钮路径。建议：每字母听音辨首音/辨词 3 题 + 拼读小词 1–2 题；书写若保留，按教材只做笔顺观看，不加评分。
- Reading time：5 句短文 + 2 道题，无逐句理解应用；不记星；答错无回链。建议：每篇 4 题（细节、词义、判断）+ 答错回到相应句高亮。

### Revision 与附录
- 7 项 backMatter 在册首页按钮里，带练习；不计星、不进间隔复习。建议：作为单元复习后的「总复习」入口，复用错题/复习中心，不新增题。

## 3. 共性问题

1. **M5 纠错在默认路径上全科缺失（代码追踪）**：答错回到讲解屏的实现只在 `LevelPage`（`onBackToLearn` + `ErrorExplanationCard`），而四个步骤（认读、听选、补全对话、本课小测）全被游戏顶替（`lessonStepGameBuilders`/`lessonEmbeddedBuilders`），`LevelPage` 在 18 课主路径上走不到，只能经「单元总览」进入。四个游戏的答错处理：词卡拖拼可无限重拼、连错 2 次自动摆好第一块；点词成句点错只提示、连错 2 次亮出下一张；对话摆演答错出结果动画再重选；消除配对不配对即重来。**都是原题重做，没有回到讲该点的学屏，也没有换同点不同题再练**。学页内唯一的回链是 `LearnFlowPage` 的小检查（全册 20 道、每课 1–2 道，答错重放一屏，连错 2 次放行）。
2. **「玩完即 1★」，不按掌握判（代码追踪）**：`lesson_list_page.dart` 里 `bankStepStars(...).clamp(1, 3)`，首次答对 0% 也记 ≥1★；步骤解锁与「练」灯只看 ≥1★，完成即点亮、即解锁下一课。再加上学页有「跳过本课学习」（两下点完即记「已学」，首次也可用）。结果：灯与星表示「走完」，不表示「学会」。标准的 80%/≥5 题门槛在默认路径不起作用。
3. **M6 巩固缺（代码追踪）**：①间隔复习登记只在 `Progress.applyMastery`，它只被 `LevelPage` 结算调用；默认路径的游戏只写 `progress.record(stepId, stars)`，**不写首答记录（`recordAttempts`）、不判 2★、不登记 1/3/7/15 天复习**，做完一遍进不了复习队列，3★ 在默认路径上不可达。②「本课要点」卡在学习结束时出现（练习之前），练完的结算页只列「玩到的词/句」，没有按知识点回顾、没有标出还没掌握的点。
4. **练习量与分布（数据推断）**：每课默认练一练约 3–4 关（第 1 课 3 关，其余 4 关），每关一局约 5–12 项；每点首轮出现平均 0–3 次，Project 点全部 0 次；多数点既没有 5 道识别也没有 5 道应用。题库 `choose` 等几乎不进入默认路径。数据标注与课不一致加剧不均：U1 第 2 课点词成句本课 0 句、U2 第 3 课消除配对本课 0 词对、U3 第 2 课 14 词超过一局 12 个上限、U6 第 3 课对话只有 1 个 1 步场景、Listen and do/chant 的学页位置与 kp-map 归属课不一致。
5. **M4 迁移无专门保证**：没有「新情境题」的标注与统计；对话摆演场景是自编的，对句型点是部分迁移，词类点没有。
6. **听—看—说缺「说」**：默认路径没有任何开口环节（`ReadAlongPage` 只在学习卡片回退页里，跟读评分在游戏大厅里且 `lesson_play.json` 的 `hubOffline` 已把「跟读」列为离线；`LearnFlowPage` 无跟读）。standard 第五节要求词「听—看—说」各一次，「说」整册缺（跟读录音涉及未成年人个人信息，上线前须法务复核，见 0081 第 10 条）。
7. **默认路径外的入口**：字母与阅读、Revision/附录、课本小活动（Listen and do/数一数/单双数）、单元验收、复习中心都不在主按钮路径上；其中 Listen and chant、odd/even、sleep/sing/hop/swim 只在小活动里且标注「不要求掌握」，等于该点在默认路径上无学无练。
8. **kp-map 状态不可信（沿用 recount-5）**：4 条 `gap`（U3 Listen and do、U4 Start to read、U6 chant、U6 odd/even）里，U3、U6 的确是真缺口；`covered` 多是因为命中题库（不在默认路径）。建议 kp-map 增加「默认路径题数」字段，由脚本从游戏数据统计。

## 4. 建议的 WBS 行草案（编号留空）

排序：先通用类（影响全部 18 课，是课级补题的前置），再按缺口多→少排各课。每行不超过一课或一类问题。验收口径统一：同一课按 standard 逐点重判，由审核泳道出报告；不得以「题库里有」代替「默认路径走到」。

### 通用类（前置）

| 编号 | 标题 | 范围文件 | 依赖 | 验收口径 |
|---|---|---|---|---|---|---|---|
| （空） | 默认路径答错回链+换题（M5） | `apps/english/lib/ui/lesson_practice_page.dart`、四个游戏的 round/page（`word_drag_*`、`sentence_tap_*`、`dialogue_play_*`、`match_clear_*`）、`lib/domain/lesson_catalog.dart`；回链落点用 `LearnFlowPage(initialScreen)` 已有能力 | 无 | 任一课同一点答错 2 次，结算前回到讲该点的屏，回来后出同点不同题（非原题）；widget 测试覆盖；一组仍约 5 分钟、同题型连续 ≤3 |
| （空） | 默认路径记首答并登记间隔复习（M6） | `apps/english/lib/domain/progress.dart`、`lib/ui/lesson_list_page.dart`、各游戏结算回调 | 上一行 | 练一练结束后 `Progress.attempts` 有按知识点的首答，首次 2★ 登记 1/3/7/15 天复习；3★ 经复习中心达成；练一练结算页有按知识点的回顾 |
| （空） | 星级按首答正确率，不再「玩完即 1★」 | `apps/english/lib/ui/lesson_list_page.dart`（`clamp(1,3)`）、`lib/domain/lesson_catalog.dart` | 上一行；需总监决定（改变解锁规则属中事） | 正确率 <60% 不点亮「练」灯、不解锁下一课；仍有补练入口，不扣血不惩罚（0043/不累七条） |
| （空） | 数据：各游戏 `lesson` 标注核对与分布 | `assets/data/pep/sentence_tap.json`、`match_clear.json`、`dialogue_play.json`、`lesson_play.json` | 无 | 每课各游戏本课标注项数够本课各点所需；U1 第 2 课点词成句、U2 第 3 课消除配对、U6 第 3 课对话补齐；「每课每点首轮出现数」统计脚本入库并出表 |
| （空） | 默认路径加开口环节（说）并过法务 | `apps/english/lib/ui/learn_flow_page.dart`、`lib/ui/read_along_page.dart` | 法务复核（0081 第 10 条）；本机回放自检、不评分不上传 | 每课词/句各 1 次跟读自检；录音不离开设备；法务结论入库 |

### 按课（缺口多→少）

| 编号 | 标题 | 范围文件 | 依赖 | 验收口径 |
|---|---|---|---|---|---|---|---|
| （空） | U6-B 补学补练：Listen and chant、odd/even、数字与钱 | `assets/learn/pep/unit6.json`、`assets/data/pep/textbook_activities.json`、`lesson_play.json` | 数据标注行；recount-5 Q2 先对齐歌谣内容 | 6 个点 M1 全有；chant/odd-even 并入练一练；每点识别+应用够数；设计经总监定稿 |
| （空） | U1-A 补 Listen and do 与身体词 | `assets/learn/pep/unit1.json`、`dialogue_play.json`、`match_clear.json` | 数据标注行 | 两个 Listen and do 点首轮出现达标；身体词每词有听/看两类题 |
| （空） | U3-A 补 Listen and do 动作词与宠物对话 | `assets/learn/pep/unit3.json`、`textbook_activities.json`、`lesson_play.json` | 数据标注行 | sleep/sing/hop/swim 学页有且练一练里有；宠物对话 5 句达标 |
| （空） | U3-B 补词量与对话 | `assets/data/pep/unit3.json`、词卡拖拼一局取词数、`dialogue_play.json` | 数据标注行 | 14 词首轮全部可达；动物园对话与 Start to read 达标 |
| （空） | U2-B 补 I have、cousin、Start to read | `sentence_tap.json`、`dialogue_play.json`、`unit2.json` | 数据标注行 | 3 个零出现点达标 |
| （空） | U4-B 补 need help 与 Start to read | `assets/data/pep/explain_manifest.json`、`sentence_tap.json`、`unit4.json` | 无 | The school gardens need help. 有讲解有练习；Start to read 达标 |
| （空） | U5-A 补问答与混色 | `assets/learn/pep/unit5.json`、`dialogue_play.json`、`textbook_activities.json` | 数据标注行 | What colour is it? 与混色达标；It's orange 学页有 |
| （空） | U5-B 补 Listen and do | `assets/learn/pep/unit5.json`、`dialogue_play.json` | 数据标注行 | 学页在本课；该点达标 |
| （空） | U2-A 补 chant | `assets/learn/pep/unit2.json`、`dialogue_play.json` | 数据标注行 | 学页在本课；练习达标 |
| （空） | U6-A 补 How old/Me too | `dialogue_play.json`、`sentence_tap.json` | 数据标注行 | 该点首轮达标 |
| （空） | U1-B 标注与动作词 | `sentence_tap.json`、`match_clear.json` | 数据标注行 | 句型点与动作词每点达标 |
| （空） | U4-A 补 No, I don't. | `dialogue_play.json` | 数据标注行 | 否定回答专项达标 |
| （空） | 六课 Project 与 Self-check 练习（U1–U6 的 C 课，一类问题） | 各单元 `lesson_play.json`、`question_bank/unit*_choose.json`（复用 Self-check 题） | 设计经总监定稿 | 每个 Project 课有 Self-check 自评 + 5 题回顾；不超出教材范围，不新增游戏 |
| （空） | 字母与阅读并入课路径（一类问题） | `apps/english/lib/ui/pep_extras_page.dart`、`assets/learn/pep/letters.json`、`reading_time.json` | M5/M6 通用行 | 入口在课卡主路径上；每字母 ≥3 题、每篇阅读 ≥4 题；答错回到字母卡/句子；记进度 |
| （空） | Revision 与附录入复习中心（一类问题） | `apps/english/lib/ui/pep_appendix_page.dart`、`lib/domain/spaced_review.dart` | M6 通用行 | 复习中心可进；练习计入复习排程 |
| （空） | kp-map 增加默认路径题数字段（一类问题） | `apps/english/tool/gen_kp_map.py`、`docs/data/english-pep-g3a-lesson-kp-map.json` | 数据标注行 | 重跑脚本，每点给出默认路径题数；与本表一致 |

## 5. 局限（如实）

- 未运行 flutter（环境缺失），无实测；全部结论为代码追踪与数据推断，**不是真实学生验证**。「掌握」最终要靠真实学生测。
- 首轮出现次数用字符串匹配估计，对词形变化与标点处理有误差；不同种子/再来一组会换内容，真实每点接触次数可能更高；但「首轮」才是「做完一遍」的口径。
- 未核对音频、插画、答案正确性、界面渲染。
- 未对 Revision/附录逐页核点（只核了入口与性质）。
