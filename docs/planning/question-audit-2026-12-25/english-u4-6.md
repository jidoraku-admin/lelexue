# 英语 Unit 4–6 逐题核对（2026-12-25，只读，未改 apps/）

核对依据：CLAUDE.md、决定 0085（紧扣教材）、`docs/planning/textbook-alignment/english.md` 第一节（教材知识点与页码）、`docs/data/english-pep-g3a-lesson-kp-map.json`。教材 PDF 读不到，教材怎么写的拿不准的一律进「待对课本」，没有凭印象改。

**先说结论（Unit 4 错位）**：任务说明里「已知 Unit 4 整单元错位」是早先审计的结论。当前 main 上 Unit 4 的题库（52 题）、`unit4.json`、`cards/unit4.json`、`learn/pep/unit4.json`、match_clear/sentence_tap/guess_sort/ruin_puzzle 已全部按教材 p40–47（Do you like…?、水果、How can we help?、Plants need air, water and sun、p45 Start to read、Project 纸花园）重写。全量 grep `seed|leaf|short|Look at|I see (three|five|seven|ten)`、`Ben`、`Tom` 在 U4–6 范围内为 0 命中，**没有旧版错位题可列**。下面列的是重写之后仍存在的问题。

---

## 1 核对范围与口径

### 1.1 实际被产品加载的文件（grep 加载处确认）

| 数据 | 文件 | 加载处 | 条数 |
|---|---|---|---|
| 选择题 choose | `assets/data/pep/question_bank/unit{4,5,6}_choose.json` | `ui/ruin_page.dart`（关卡）、`data/acceptance_bank.dart`（验收卷，**不带 salt 洗牌**） | U4 30 / U5 35 / U6 37 = 102 |
| 听选 listen_choose | `unit{4,5,6}_listen_choose.json` | `ui/treasure_page.dart`、`question_router.dart` | 10 / 13 / 17 = 40 |
| 补全对话 complete_dialogue | `unit{4,5,6}_complete_dialogue.json` | `ui/dialogue_branch_page.dart` | 4 / 8 / 7 = 19 |
| 阅读判断 judge_passage | `unit{4,5,6}_judge_passage.json` | `question_router.dart` → `PassagePage` | 4 / 5 / 7 = 16 |
| 句型转换 transform | `unit{4,5,6}_transform.json` | `ui/gate_page.dart` | 4 / 5 / 8 = 17 |
| **小计 题库** | 15 个文件 | `QuestionTypeBankRepository` 五类都会加载 | **194**（U4 52 / U5 66 / U6 76） |
| 认词关（**代码生成**，不在题库文件里） | 由 `unit{4,5,6}.json` 的 words 经 `UnitLoader._wordQuestion` 生成 | `domain/unit_loader.dart` | 19 / 17 / 16 = 52 |
| 学页小检查 | `assets/learn/pep/unit{4,5,6}.json` 的 `check` 屏（u4-a/b/c/d、u5-a/b/c/d、u6-a/b/c/d） | `ui/learn_flow_page.dart` | 12 |
| Reading time 题 | `learn/pep/reading_time.json` 的 u4/u5/u6 三篇 | `ui/pep_extras_page.dart` | 6 |
| Letters and sounds 听首音 | `learn/pep/letters.json` 的 u4/u5/u6 三页（另有 readWords 14 个词） | `ui/pep_extras_page.dart` | 13 |
| 附录/复习题 | `learn/pep/appendix.json`：appendix1 s4–s6（6）、appendix2 u4–u6 歌谣（6）、appendix5 e4–e6（6）、revision r1–r4（12，跨单元）、appendix6Practice（3，跨单元） | `ui/pep_appendix_page.dart` | 33 |
| 游戏数据 | `match_clear.json` U4–6（23 对）、`sentence_tap.json` U4–6（17 句）、`guess_sort.json` U4–6（18 项）、`ruin_puzzle.json` U4–6（9 段）、`shop_stall.json` unit6（8 单）；`exam_hall.json` U4–6 只含任务配置（3 条，另计） | `ui/*_page.dart`（见 lesson_play_games.dart） | 75 |
| 配套文案（读，不计题） | `unit{4,5,6}.json`（词 52、句 31）、`cards/unit{4,5,6}.json`（词卡例句 52、句型 33、语法 12、错因反馈 18）、`explain_manifest.json` u4–u6 讲解脚本 9 条、`story_open_u{4,5,6}.json` | 各页 | — |

**核对总题数 = 194 + 52 + 12 + 6 + 13 + 33 + 75 = 385 题/条**（不含 exam_hall 配置、配套文案）。

### 1.2 Dart 内嵌题
`apps/english/lib` 全量检索：没有内嵌 U4–6 的题目、选项、答案。`question_type_bank.dart`、`acceptance_bank.dart` 只是读 JSON；`fish_food_adapter.dart` 是食物词表（取词用）；`feedback_entry.dart` 的示例文案是通用的；`immediate_feedback.dart`/`encouragement.dart` 的答对/答错文案是通用文案，不含 U4–6 内容。答错时的单元专属反馈来自 `cards/unit4–6.json` 的 `errors`，已读（错因规则「banana 有三个 a，grape 末尾有 e」「colour 里有 ou」「o'clock 里有撇号」等均正确）。

### 1.3 未被使用/无数据的死条目（单列）
- `docs/data/english-u4-6-listen-audio-manifest.json` 只是音频生成清单，不是题。
- `listen_place.json` 只有 unit1，`dialogue_play.json` 只有 unit1–3，`read_along_score.json` 只有 unit1–2：U4–6 没有这三类数据。但 `assets/data/lesson_play.json` 的「第 2 课」仍列 listen_place、shop_stall，「第 3 课」仍列 dialogue_play、exam_hall——按课号不分单元，所以 **U4、U5 的第 2 课会点到没有数据的 listen_place、shop_stall；U4–6 第 3 课会点到没有数据的 dialogue_play（是否被隐藏要看 `lesson_play_probe.dart`，本次未跑 App）**。`exam_hall.json` 里 U4–6 的 `listen_place` 任务取不到题会被跳过（`exam_hall_adapter.dart`），只剩拼词、拼句两式。

### 1.4 脚本（全量跑，`python3 -I`，放在 `docs/planning/question-audit-2026-12-25/scripts/`）

| 脚本 | 验什么 | 结果 |
|---|---|---|
| `english_u4-6_dump.py` | 把 194 题导成可读文本，逐条人工读 | 194 条全读 |
| `english_u4-6_qb_checks.py` | 答案下标在选项内、选项重复、题干重复、解析是否带答案文字 | 答案下标全部合法；无选项重复；题干重复 3 组（Self-check 通用题，见 §2 #19 备注）；「解析不含答案文字」的 40 条人工看过，除 §2 列出的外只是解析换了说法 |
| `english_u4-6_shuffle_dist.py` | 按 `packages/shared` 的 `shuffleChoiceOptions`（FNV1a+splitmix32）移植，算**洗牌后**正确答案位置 | 见 1.5（Python 移植，未用 Dart 对拍；U4 choose 的 salt=3 使最大占比从 0.60 降到 0.40，与 EN-T-380 目标吻合，可作旁证） |
| `english_u4-6_numbers_colours.py` | 解析里「英文词 是 数字/中文」与词表对照、judge_passage 提问人/答案人是否在对话里、解析里的说话人与对话是否一致 | 抓出 §2 的 jp006、jp007、jp002，及 orange 释义不一致 |
| `english_u4-6_vocab_range.py` | 题库英文词是否在「本单元及之前」教材词表内 | 抓出 §4 的提前/词表外词，其余（人名、Self-check、Project、Start to read 等教材板块名）人工判为正常 |
| `english_u4-6_audio_check.py` | 听选 audio、match_clear、sentence_tap、shop_stall 的音频是否在 `audio_index.json` 且 wav 存在 | 听选、match_clear、sentence_tap 全有；**shop_stall 8 句全无**（§5） |
| `english_u4-6_dups.py` | 同音频/同选项集同答案重复 | §2 #18、#19 |
| `english_u4-6_games.py` | match_clear 格数 vs 词对数、shop_stall 订单与 wants、guess_sort 分组、sentence_tap/ruin 句子是否在句型表、各游戏有数据的单元 | 抓出 U5 match_clear 少 1 对 |
| `english_u4-6_word_quiz_sim.py` | 复刻 `_wordQuestion` 的干扰项选取，生成 52 道认词题并查释义重叠 | 抓出 U6 old/year 释义重叠 |

数字类（U6 数字词↔阿拉伯数字、shop_stall 订单句↔数量、解析里「X 是 N」）由脚本全量验，没有数值错误。U4–6 的英文拼写（题库、游戏、学页、卡片）没有发现拼写错误。

### 1.5 答案位置分布（洗牌后，用户实际看到的）

| 题库 | 位置 0/1/2/3 | 最大占比 |
|---|---|---|
| U4 全部选择类 48 | 18/13/17/0 | 0.38 |
| U5 全部选择类 61 | 20/23/17/1 | 0.38 |
| U6 全部选择类 68 | 20/18/28/2 | 0.41 |
| U4 choose 在验收卷（不带 salt）30 | 18/6/6 | **0.60** |
| U5 / U6 choose 在验收卷 | — | 0.40 / 0.49 |
| 认词关（生成）U4/U5/U6 | — | 0.37 / 0.35 / 0.31 |

原始 JSON（洗牌前）正确答案几乎全在第 1 项，但运行时都会洗牌，不是问题。结论：分布合格；只有 **U4 验收卷 60% 在第 1 项**，见 §2 #20。

### 1.6 整段课文原句
没有发现 U4–6 里整段抄课文：U4 p45 `Plants can give us many things.`、U5 p52 `Red and blue make purple.`、p55 `I like red and pink.` 都是单句句型，按 0085 属于可用的知识点。古诗不涉及。

---

## 2 确认错误

严重度：答案错 / 第二个正确 / 超纲 / 文案 / 拼写 / 重复 / 数据。题号写法：`文件 题号`，文件均在 `apps/english/assets/data/pep/question_bank/`，除非另写路径。

| # | 题号 | 错在哪 | 应改成什么 | 严重度 |
|---|---|---|---|---|
| 1 | `unit6_judge_passage.json` jp007 | 对话只有 Mike（six）和 Chen Jie（nine），没有 Sarah；答案选项「Sarah」是错的，解析也写「所以 Sarah 多」。正确答案是 Chen Jie | options 改为 `["Chen Jie","Mike","一样多","不知道"]`（answer.index 仍 0）；explanation 改为「nine 是 9，six 是 6，9 比 6 大，所以 Chen Jie 的苹果多。」 | 答案错 |
| 2 | `unit6_judge_passage.json` jp006 | 对话说话人是 Sarah 和 Wu Binbin，提问却问「Chen Jie 数到了几？」，Chen Jie 没出现 | stem 末行「Chen Jie 数到了几？」→「Sarah 数到了几？」（答案 5 不变） | 文案（题干对不上） |
| 3 | `unit5_judge_passage.json` jp002 | 解析写「Sarah 说 I like orange.。」，实际说这句的是 Chen Jie；且句末「.。」双标点 | explanation →「Chen Jie 说 I like orange.」 | 文案 |
| 4 | `unit4_choose.json` ch023 | 解析「Plants can give us many things 里，them 是它们」——这句里没有 them | explanation →「us 是「我们」，them 是「它们」（如 We can water them.）。」 | 文案 |
| 5 | U5 orange 释义「橙红色」：`unit5_listen_choose.json` lc004（答案选项）、`unit5_judge_passage.json` jp004（答案选项）、jp002（答案选项）、lc003 与 jp001（干扰项）；`unit5.json` words、`cards/unit5.json` vocab、`match_clear.json` unit5 的 orange.zh | 教材 p52 It's orange. 的 orange 是「橙色」；产品写「橙红色」，而同题解析写「orange 是橙色」，答案选项与解析自相矛盾（`learn/pep/unit5.json` u5-a 也写「橙色」） | 全部「橙红色」→「橙色」：lc003 选项3、lc004 选项1、jp001 选项4、jp002 选项1、jp004 选项1；`unit5.json` words[orange].zh；`cards/unit5.json` vocab[orange].zh；`match_clear.json` unit5 pair orange.zh（改 `unit5.json` 同时修好认词关里 orange 的释义） | 文案 |
| 6 | `unit4_transform.json` tr004 | stem「用 plants、need、air、water、sun 说一句完整的话」，只收 `Plants need air, water and sun.`；`Plants need sun, water and air.` 等另外 5 种顺序同样正确 | 方案 A：stem 末加「（按 air、water、sun 的顺序）」；方案 B：accepted 增加其余 5 种顺序 | 第二个正确 |
| 7 | `unit6_transform.json` tr002 | stem「回答 How old are you?，说你八岁（用 I'm）」，只收 `I'm eight years old.`/`I am eight years old.`；`I'm eight.`（附录 5 e5 自己的示范答案）也对 | accepted 增加 `"I'm eight."`、`"I am eight."` | 第二个正确 |
| 8 | 含撇号的 transform：u4 tr002（`No, I don't.`）、u5 tr002（`It's black.`）、u5 tr004（`It's blue.`）、u6 tr004（`It's seven o'clock.`）（u6 tr002 同理，已在 #7） | `lib/domain/judge_transform.dart` 的 `_norm` 只去标点、转小写，不处理弯引号 `’`；输入法常打出 `’`，答对也判错 | `_norm` 加 `.replaceAll('’', "'")`（代码在 apps/english/lib，交英语开发）；或每题 accepted 补 `’` 版本 | 第二个正确（输入法差异） |
| 9 | `ruin_puzzle.json` unit4 u4-p3 | chunks `["How can we help?","We can water the flowers.","Plants need air, water and sun."]`；`Plants need … / How can we help? / We can water …` 同样通顺，按标准顺序才算对 | chunks 改为 `["The school gardens need help.","How can we help?","We can water the flowers."]`，zh「学校的花园需要帮助。我们怎么帮忙？我们可以给花浇水。」（三句都在教材 p43，顺序唯一） | 第二个正确 |
| 10 | `ruin_puzzle.json` unit5 u5-p2「彩虹屋」 | chunks `["What colour is it?","It's white.","It's orange.","I like pink."]`：两句 It's … 与 I like pink. 的先后随意 | chunks 改为 `["What colour is it?","It's white.","I like white."]`，zh「它是什么颜色？它是白色的。我喜欢白色。」 | 第二个正确 |
| 11 | `ruin_puzzle.json` unit5 u5-p3「我喜欢的颜色」 | chunks `["I like purple.","I like brown.","It's black."]`：三句任意顺序都成立 | chunks 改为 `["What colour is it?","It's brown.","I like brown."]`，zh「它是什么颜色？它是棕色的。我喜欢棕色。」 | 第二个正确 |
| 12 | `ruin_puzzle.json` unit6 u6-p3「生日会」 | chunks `["It's seven o'clock.","Happy birthday!","Thank you!"]`：时间句放最前或最后都通顺 | chunks 改为 `["How old are you?","I'm six years old.","Happy birthday!"]`，zh「你几岁了？我六岁。生日快乐！」 | 第二个正确 |
| 13 | `unit6_listen_choose.json` lc016 | stem「这句话是谁在说？」（That's ten yuan, please.），干扰项却是「小朋友在问年龄」「客人在祝福」两个短句，与答案「店员」不是同类 | options 改为 `["店员","老师","同学"]`，answer.index 0 | 文案 |
| 14 | 认词关（生成）U6 `old` 英→中 | 选项 `['…岁；老的','年；岁','一','二']`：干扰项「年；岁」与正确释义共享「岁」，`years old` 里 year 也是「岁」，学生有理由选两个 | `unit6.json` words：`old`.zh 改「……岁」，`year`.zh 改「年」（「老的」不在本课；`cards/unit6.json`、`match_clear.json` unit6 同步） | 第二个正确 |
| 15 | `learn/pep/appendix.json` appendix5 e4 | `Do you like ___?` 标 `"unit": "Unit 3"`；教材该句型在 Unit 4 p40（Do you have a pet? 才是 Unit 3） | `"unit": "Unit 4"` | 文案 |
| 16 | `exam_hall.json` unit4/unit5/unit6 的 `scroll.text` | 「你用拼词、拼句和摆放，闯过了本单元的考场。」——U4–6 没有 listen_place 数据，实际没有「摆放」 | 改为「你用拼词和拼句，闯过了本单元的考场。」（或补 listen_place 数据后保持原文） | 文案 |
| 17 | `match_clear.json` unit5 | `grid [4,4]`=16 格需 8 对，只有 7 对；`match_clear_adapter.dart` 对 `pairs.length < rows*cols/2` 返回 null，**U5 消除配对打不开** | pairs 末尾加 `{"en":"green","zh":"绿色","img":"green","audio":"green"}`（`art/pep/words/green.svg` 已存在） | 数据 |
| 18 | `unit6_complete_dialogue.json` cd006 | 与同单元 `unit6_choose.json` ch003 同题（数数 One, two, ___, four，答 three） | 删 cd006，或改成 `A: Five, six, ____, eight.`（选项 seven / nine / ten，答 seven） | 重复 |
| 19 | 重复题：u6 lc009（=lc003，同音频 How many apples?）、u6 lc012（=lc011，同音频 One, two, three.）、u5 cd009（=cd001，题干相同、答案同类） | 同考点同音频同形式，凑数 | 删 lc009、lc012、cd009（各考点仍各有 ≥2 题）。备注：「Self-check 是做什么的？」在 U4 ch020、U5 ch025、U6 ch027 三处逐字相同，「Self-check 里，下面哪一句是要检查自己会不会说的？」U5 ch024、U6 ch026 相同，属通用题，可保留 | 重复 |
| 20 | `lib/data/acceptance_bank.dart:60` | 验收卷读 `unitN_choose.json` 时 `shuffleOptions(id, texts, index)` 没传文件里的 `shuffleSalt`，U4 choose 正确答案 60% 落在第 1 项（带 salt 是 40%） | `shuffleOptions(id, texts, index, salt: bankSalt)`，与 `choose_question.dart` 一致（代码，交英语开发） | 数据 |

**确认错误合计 27 项**：题目 23 项（#1、#2、#3、#4；#5 的 lc004、jp004 共 2；#6；#7；#8 的 4 道；#9–#12 共 4 段；#13；#14；#15；#18；#19 的 3 道）+ 游戏/数据条目 4（#16 ×3、#17）。#8 的 `_norm` 与 #20 的 `acceptance_bank` 是代码问题，不另计。

---

## 3 待对课本

| # | 题号 | 疑点 | 需要查的页/内容 |
|---|---|---|---|
| 1 | `unit4_choose` ch016、`learn/pep/unit4.json` u4-c 第 4 屏 | 题干/讲解说「chant 里问 Do you like grapes? … Yes, I do.」；english.md 只列到 p41 有 chant，没写内容 | U4 p41 chant 是否含 Do you like grapes?（若无，去掉「chant 里」三字） |
| 2 | `unit5_choose` ch013、`learn` u5-c 第 3 屏 | 「chant 里有人指着黑板问 What colour is it?」「chant 里一边指颜色一边问答」 | U5 p53 chant 内容（黑板是否出现） |
| 3 | `unit6_choose` ch022 | 「chant 里问 How old are you? 你五岁」 | U6 p65 chant 内容 |
| 4 | `unit4_choose` ch018、ch020、ch021、`learn` u4-d | ch018「彩纸剪出 flower、tree、grass，再画 sun 和 water」；ch020 解析「会的就画星」；ch021 说 Self-check 要检查 `Plants need air, water and sun.`；u4-d「哪个词不是图上要贴的植物」 | U4 p46–47 Project（纸花园用什么做、图上要贴哪些）与 Self-check（打星方式、检查哪几句） |
| 5 | `unit5_choose` ch022、ch024、ch025、`learn` u5-d | ch022「翻翻书翻开后下面写这个颜色的名字」；ch024 Self-check 含 `I like green.`；ch025 同 ch020 | U5 p58–59 Project 颜色翻翻书做法、Self-check 条目 |
| 6 | `unit6_choose` ch024、ch025、ch026、ch027、`learn` u6-d | ch024/ch025「生日卡上蜡烛数量表示年龄」；ch026 Self-check 含 `Happy birthday!` | U6 p70–71 Project 生日卡做法、Self-check 条目 |
| 7 | U5 动作口令：`unit5_choose` ch015、ch016；`unit5_listen_choose` lc009、lc010；`unit5_complete_dialogue` cd005、cd006；`unit5_judge_passage` jp005；`unit5_transform` tr005；另 `unit5.json` sentences、`cards/unit5.json`、`learn` u5-b | 产品把 `Sit down. / Turn around. / Touch the ground. / Jump up and down.` 当 p56 Listen and do 内容；english.md 只记「Black, black, sit down… 动作指令」，**Turn around / Touch the ground / Jump up and down 是否在教材无据** | U5 p56 Listen and do 的口令全文；若教材只有少数几个，其余按 0085 属超纲，需删（影响上列 9 处） |
| 8 | U5 p57 颜色含义：`unit5_choose` ch026、ch028、ch029、ch034、`learn` u5-b | 红 No!、绿 Go!、黄 Be careful!、蓝 Use again! 的对应关系取自 english.md「红/绿/蓝/黄…No!/Go!/Use again!/Be careful!」的并列顺序，是顺序推定，不是页面直读 | U5 p57 图文对应 |
| 9 | U6 p68 Listen and chant：`unit6_choose` ch035–ch042（8 题）、`learn` u6-c 第 3 屏 | 题目用 spider（8 legs、8 eyes）、child（2 legs、10 toes）、bee（4 wings、6 legs）。事实本身正确，但 spider/child/bee/legs/eyes/toes/wings 不在附录 3 词表，是否都是 chant 里的词、数字是否与 chant 一致，无法核实；若 chant 用别的动物或数，8 题全错位 | U6 p68 chant 全部名词与数字 |
| 10 | `unit6.json` words[six].page = 67 | 认词关解析会显示「（课本第 67 页）」；english.md 写 six–ten 的 Let's learn 在 p68，p67 出现的是 ten（I have ten yuan） | six 首次出现页（67 还是 68） |
| 11 | `learn/pep/letters.json` u6 readWords `["van","win","box","yes","zip"]`；`appendix.json` appendix2 u5-chant（Qq–Tt）与 u6-chant（Uu–Zz） | english.md 对 U4、U5 读词（hop men nap pig；quit rot set tap tub）有记录且吻合，U6 读词只写「听尾音」；附录 2 歌谣把 Uu 放进 U6 歌谣，而 Letters 页 Uu 在 U5（p54） | U6 p66 读词列表；附录 2 p82 歌谣分段 |
| 12 | `appendix.json` appendix5 e4–e6 的 textbookPage（均 p90）、appendix1 s4–s6（p79） | english.md 只记附录 5 为 p89–90、附录 1 为 p78–79，未分条记页码 | 附录 5 每条的页码；附录 1 第 4–6 首的页码 |

**待对课本合计 45 条**（按题/条去重：#1 2、#2 2、#3 1、#4 4、#5 4、#6 5、#7 9、#8 5、#9 9、#10 1、#11 3；#12 为页码核对，不计）。

---

## 4 超纲或不符本课

| # | 题号 | 问题 | 改法（原文→改后） |
|---|---|---|---|
| 1 | `unit4_choose` ch019 | 「This is my paper garden.」是自造句型，paper 不在本册词表（教材 p47 分享句是 We can help them.） | stem「纸花园做好后，介绍时可以说哪一句？」→「纸花园做好后，分享时可以说哪一句？」；options[0]「This is my paper garden.」→「We can help them.」；explanation「介绍作品用 This is my paper garden.」→「分享时说 We can help them.（我们可以帮助它们）。」（句子取自 english.md p47，仍须 §3 #4 复核） |
| 2 | `unit4_complete_dialogue` cd004 | 「What do plants need?」不是教材句型（教材 p45 是 What does this fruit tree need?）；干扰项 `see` 是 U5 才学（p52 What colours do you see?） | stem「A: What do plants need?\nB: Plants ____ air, water and sun.」→「Plants ____ air, water and sun.」；options「need / are / see」→「need / are / like」 |
| 3 | `unit4_choose` ch018 | 干扰项 `pen、book、bag` 不在本册词表（pen、bag 只是 Letters and sounds 例词，book 整册没有） | options[1]「pen、book、bag」→「ear、eye、mouth」（U1 词） |
| 4 | `unit4_choose` ch007 | 干扰项「What colour is it?」是 Unit 5 句型（提前） | options[2]「What colour is it?」→「Do you like the farm?」 |
| 5 | `unit4_choose` ch016 | 干扰项「It's blue.」含 U5 词 blue（提前） | options[2]「It's blue.」→「It's a cat.」 |
| 6 | `unit4_choose` ch017、`learn/pep/unit4.json` u4-c 第 4 屏 | 「多个时词尾加 s」是语法规则，教材只给出 apples 等词形，不讲复数规则 | ch017 stem「说「很多个苹果」，水果词要写成：」→「Do you like ___?（苹果，多个）空格填：」，explanation「多个时词尾加 s：apples。」→「教材里写作 apples（Do you like apples?）。」；u4-c 屏文字「水果多个时词尾加 s，如 apples。」→「水果在这里写成 apples、bananas、grapes、oranges。」 |
| 7 | `unit5_complete_dialogue` cd002、`cards/unit5.json` sentences[0].examples | 「What colour is the cat?」「What colour is the bird?」：教材只有 What colour is it? | cd002 stem「A: What colour is the cat?\nB: ____ black.」→「A: What colour is it?\nB: ____ black.」；cards 例句「What colour is the bird?」→「What colour is it?」 |
| 8 | `unit5_complete_dialogue` cd003、cd010 | 「I like brown, too.」「I like pink, too.」不是教材句型（教材 p55 是 I like red and pink.） | cd003 → stem「A: What colours do you like?\nB: I ____ red and pink.」options「like / am / it's」，answer 0，explanation「回答喜欢的颜色用 I like ___ and ___.」；cd010 → stem「A: What colours do you like?\nB: ____」options「I like purple and brown. / It's purple and brown. / Bye.」，answer 0 |
| 9 | `unit5_choose` ch014、ch024 | 干扰项「How old are you?」是 Unit 6 句型（提前） | ch014 options[2]→「Nice to meet you.」；ch024 options[1]→「Hello!」 |
| 10 | `unit5_judge_passage` jp005 | 说话人「Teacher」不在本册词表 | 「Teacher:」→「Miss White:」（U3 词） |
| 11 | `cards/unit5.json` vocab 例句 bear/duck/sea | 「The bear is brown.」「The duck is yellow.」「The sea is blue.」是 The X is Y. 句型，教材（p53）是 a yellow duck、a brown bear、blue sea 短语 | bear →「a brown bear」；duck →「a yellow duck」；sea →「blue sea」 |
| 12 | `cards/unit4.json` give 例句 | 「Plants give us fruit.」fruit 不在词表，句型也与教材 p45 不同 | →「Plants can give us many things.」 |
| 13 | `cards/unit6.json` cut 例句 | 「Let us cut the cake.」Let us 不是教材写法 | →「Let's cut the cake.」（Let's 在 U3 p31） |
| 14 | `unit5.json` lessons / `learn/pep/unit5.json` u5-a、u5-b | 课与教材板块错位：教材 Part A（p52–53）是 green、blue、orange、purple、brown、yellow、duck、bear、sea、make；Part B（p55–56）是 pink、white、black、draw、some（red、orange 两处都出现）。产品 u5-a 讲 blue、black、white、orange（black、white 提前到 A 课），u5-b 讲 pink、purple、brown、make（purple、brown、make 滞后到 B 课） | `unit5.json` u5-a.words 改 `["green","blue","orange","purple","brown","yellow","red","colour","make"]`，u5-b.words 改 `["pink","white","black","draw","some"]`；`learn/pep/unit5.json` 两课的 vocab 屏按此换位（同单元内换位，不涉及超出本册） |
| 15 | 题目 `lesson` 标注与教材板块不一致（不影响答案） | U4 ch016/ch017 内容是 A 课（p40–41）标成 L3；U5 ch013/ch014、ch019–ch021 内容在 A 课（p52–53）标成 L3；U6 ch035–ch042 是 B 课（p68）标成 L3 | ch016、ch017 `lesson` 改 1；ch013、ch014、ch019、ch020、ch021 改 1；ch035–ch042 改 2 |

**超纲/不符本课合计 21 项**：题目 12（u4 ch019、cd004、ch018、ch007、ch016、ch017；u5 cd002、cd003、cd010、ch014、ch024、jp005）+ 配套文案/课归属 9（u4-c 学页 1、cards 5［bird 句、bear/duck/sea 三条、fruit 句］、Let us 1、u5-a/u5-b 2）；#15 课号标注不计。

---

## 5 其他发现（不计入上面三张表）

1. **shop_stall U6**：8 条订单的 `audio` 句子（How many apples? Two. 等）在 `audio_index.json` 里都没有，游戏里会静默无声；`shop_stall.json` 的 note 写「数量对了再说 That's ten yuan, please. / Here you are.」，但 `shop_stall_round.dart`/`shop_stall_page.dart` 里没有 yuan 流程（grep 为 0）。建议：给 8 句补 wav 并登记 `audio_index.json`；note 与代码对齐。
2. **U4–6 listen_place / dialogue_play 无数据**：见 1.3，影响 `lesson_play.json` 第 2、3 课入口。
3. 题库文件 `validation: "passed"`，但本次逐题核对发现 §2 的错题，建议修正后重新走校验。
4. `learn/pep/unit5.json` 的 `source` 仍写「课本页码与逐词核对待 EN-T-261 词表定稿后补，当前无 PDF 可对照」，已过期。
5. `unit4_choose.json`、`unit4_listen_choose.json` 文件顶层有两个 `shuffleSalt`（重复键，值相同），无害，可顺手去重。
6. Revision r1、r3、r4 与 appendix6 练习是 U1–U3 内容/跨单元，逐条读过，无错；r2（数量/颜色/怎么帮忙）无错。U1–3 的 appendix/reading/letters 由另一位核对。

---

## 6 统计汇总

- 共核对 **385** 题/条（题库 194、认词关生成 52、学页小检查 12、Reading time 6、听首音 13、附录/复习 33、游戏 75）。
- **确认错 27**（题目 23 + 游戏/数据条目 4；另有 2 处代码问题：`judge_transform._norm` 弯引号、`acceptance_bank` 缺 salt，不计）。
- **待对课本 45**。
- **超纲/不符本课 21**。
- 答案位置分布：题库洗牌后最大占比 0.38–0.41，合格；仅 U4 验收卷 0.60（§2 #20）。
- 若 §3 #7（U5 动作口令）、#9（U6 p68 chant 8 题）对课本后确认不在教材，按 0085 须整组删除（9 + 9 处）。
