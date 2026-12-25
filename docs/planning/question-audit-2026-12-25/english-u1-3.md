# 英语 Unit 1–3 逐题核对（2026-12-25）

核对人：英语 U1–3 块审计泳道（只读，未改 apps/）。教材：人教版 PEP 三上（吴欣主编）。依据：决定 0085、`docs/planning/textbook-alignment/english.md`、`docs/source-texts/english-g3a-*`（内部核验用原文，U2 p16–20、U3 p28–33 等页有文字；**U1 p4–8、U3 p34–35（Project/Self-check）无原页文字**，凡依赖这几页的疑点一律标「待对课本」）、`docs/data/english-pep-g3a-vocab.json`。

## 1) 核对范围与口径

### 1.1 文件与题数（均确认被产品加载）

| 类别 | 文件 | 题数 | 加载处 |
|---|---|---|---|
| 题库 choose | `apps/english/assets/data/pep/question_bank/unit{1,2,3}_choose.json` | 34 / 21 / 33 = 88 | ruin_page、acceptance_bank |
| complete_dialogue | `unit{1,2,3}_complete_dialogue.json` | 7 / 7 / 9 = 23 | dialogue_branch_page |
| judge_passage | `unit{1,2,3}_judge_passage.json` | 5 / 5 / 7 = 17 | passage_question |
| listen_choose | `unit{1,2,3}_listen_choose.json` | 10 / 13 / 17 = 40 | treasure_page |
| transform | `unit{1,2,3}_transform.json` | 6 / 5 / 7 = 18 | gate_page、judge_transform |
| 题库小计 | 15 个文件 | **186** | |
| 学页小检查 | `assets/learn/pep/unit{1,2,3}.json` 的 check | 6 / 4 / 4 = 14 | learn_script |
| match_clear | `data/pep/match_clear.json` unit1–3 | 7+8+8 = 23 对 | match_clear_page |
| sentence_tap | `sentence_tap.json` unit1–3 | 6+6+5 = 17 句 | sentence_tap_page |
| read_along_score | `read_along_score.json` unit1–2（U3 无数据） | 6+6 = 12 句 | |
| ruin_puzzle | `ruin_puzzle.json` unit1–3 | 3+3+3 = 9 段 | ruin_puzzle_page |
| guess_sort | `guess_sort.json` unit1–3 | 9+8+6 = 23 项 | guess_sort_page、sort_box_page |
| dialogue_play | `dialogue_play.json` unit1–3 | 5+4+4 = 13 步 | dialogue_play_page |
| listen_place | `listen_place.json` 仅 unit1 | 5 条指令 | listen_place_page、exam_hall |
| 字母 listenFirstSound | `learn/pep/letters.json` 前 3 页 | 12 | pep_extras_page |
| Reading time | `learn/pep/reading_time.json` 前 3 篇 | 6 题 | |
| 附录 1/2/5（标 Unit 1–3 的） | `learn/pep/appendix.json` | 6+6+8 = 20 | pep_appendix_page |
| **总计** | | **186 + 154 = 340 题/条** | |

另读（不计入题数）：`cards/unit{1,2,3}.json` 的词卡例句 56 条、句型卡 17 条、错因模板 18 条；`unit1–3.json` 的 words/sentences/knowledgePoints/lessons（该文件里**没有练习题**，只有词、句型、知识点、课）。

**无数据 / 死项**：`shop_stall.json` 无 unit1–3 数据（决定 EN-T-329 已删）；`listen_place.json` 无 unit2、unit3；`read_along_score.json` 无 unit3；`lesson_play.json` 第 2 课仍列 listen_place、shop_stall，`lesson_play_probe.dart` 会把没数据的按钮灰掉（正常）。**待查（代码）**：`exam_hall.json` 的 unit2、unit3 仍含 `listen_place` 任务（各 2 题），但 listen_place 无这两单元数据，`exam_hall_adapter`/`listen_place_adapter` 遇空数据是否崩溃或少一关，需开发实测。未发现整份未被加载的 U1–3 题库文件。

### 1.2 脚本全量验证（`python3 -I` 运行）

- `docs/planning/question-audit-2026-12-25/scripts/english_u1-3_bank.py`：186 题全量——id 重复、答案下标越界、选项重复、解析提及干扰项而不提正确项、a/an 冠词、重复题干、题干/选项里出现不属于本单元及以前词表的英文词（对 `docs/data/english-pep-g3a-vocab.json`）、**答案位置分布**（移植了 `shuffleChoiceOptions` 的 fnv1a+splitmix32 算法，按加载时的洗牌结果统计）。
- `scripts/english_u1-3_games.py`：游戏数据全量——图/音频文件存在性、zh 与词表一致性、配对数与格数、碎片数与中文句数、每步恰一个正确回应、单步词汇超单元、学页小检查答案越界、字母首音与答案一致、附录/阅读答案下标。

脚本结论：
- 结构全部合法：186 题无重复 id、无越界、无选项重复；match_clear 图/音频齐全；dialogue_play 每步恰好 1 个正确；letters 首音 12 题全对。
- **答案位置（洗牌后）**：3 选项题 150 道，位置 A/B/C = 50/50/50；4 选项题 17 道 = 1/5/5/6（位置 A 偏少，无问题）；2 选项 1 道。洗牌前原始数据 145/186 的答案在第一项，但产品加载时按题 id 固定洗牌，实际分布均匀，**无「答案总在同一处」问题**。
- a/an 命中的 2 处（u03.ch006 的 "a elephant"、u03.tr002 的 "a elephant"）是故意设的错误选项/错句，不是错误。
- 整段课文原句：未发现抄整段（题干多为自编情景；Listen and chant 只出现 "How do you do?" 等单句）。
- 重复题干：见 E18。

### 1.3 人工逐条读

186 道题库题的题干/选项/答案/解析全部逐条读完（用脚本导成文本分 4 段读）；14 条学页小检查、全部游戏数据、字母/阅读/附录 20 条、卡片例句全部逐条读。教材比对用上面列的 source-texts（U2 p16–20 的 Let's talk/learn/chant、U3 p28–33 的 Let's talk/learn/chant、U1 p9–13 的 Start to read/Project/Self-check/Reading time），U1 p4–8 与 U3 p34–35 只能引 `textbook-alignment/recount-*` 的既有对照记录。

## 2) 确认错误

| # | 题号（文件+id/序号） | 错在哪 | 应改成什么 | 严重度 |
|---|---|---|---|---|
| E1 | `unit1_choose.json` u01.ch013 | 原题干「有人问 Am I a good friend? 你觉得他是好朋友，应该答：」——别人问 "Am I…?" 时，回答者应说 **Yes, you are.**，选项 A「Yes, I am.」在此情景下是错的（chant 里是自问自答）。 | 题干改为「chant 里自己问自己：Am I a good friend? 觉得自己是好朋友，应该答：」，答案 A 不变；解析改为「问句是 Am I，自己回答用 Yes, I am.」 | 答案错（情景矛盾） |
| E2 | `unit1_complete_dialogue.json` u01.cd004 | 题干「A: My friend needs help.\nB: I ____.」选项 share/smile/bye：① "needs" 是 U4 词（need 属 Unit 4 p43）；② 解析写「朋友没有铅笔，可以 share」，与题干（只说需要帮助）不符；③ smile 在语义上也说得通（I smile）。 | 题干改为「A: Oh no! I have no book.\nB: It's OK. I ____ my book with you.」，选项 share / smile / bye，答案 share；解析改为「share 是分享：I share my book with you.」 | 解析不符 + 超纲词 + 第二个可能对 |
| E3 | `unit2_judge_passage.json` u02.jp003 | 对话「Mike: Is that your aunt?\nChen Jie: No, it's my mum.」问「那个人是 Sarah 的什么人？」，但回答的人是 Chen Jie；解析又写「Sarah 说 No, it's my mum.」，三处说话人不一致。 | 第二行改为「Sarah: No, it's my mum.」，解析不变 | 答案错（对象不一致） |
| E4 | `unit2_judge_passage.json` u02.jp005 | 「Sarah: I have a big family.\nChen Jie: I have a grandpa and a grandma.」问「这段话在说什么」答「Sarah 的家人」，解析「Sarah 在说家里有爷爷和奶奶」——说爷爷奶奶的是 Chen Jie，答案与对话矛盾。 | 题干改为「Sarah: I have a big family.\nSarah: I have a grandpa and a grandma.\n这段话在说什么？」；解析「Sarah 说家里有爷爷和奶奶。」 | 答案错（说话人） |
| E5 | `unit2_choose.json` u02.ch005 | 「想确认旁边的男孩是不是你的哥哥，应该问：Is this your brother?」——若是「你的」哥哥，你自己就知道了，不需要问；歧义。 | 题干改为「同学旁边站着一个男孩，你想问他是不是同学的哥哥，应该问：」，选项/答案不变 | 题干歧义 |
| E6 | `ruin_puzzle.json` unit2 u2-p1 的 zh | zh 为「这是我的妈妈。很高兴认识你。很高兴认识你。」，第三块 "Nice to meet you too." 的中文重复了第二句。 | zh 改为「这是我的妈妈。很高兴认识你。我也很高兴认识你。」 | 文案 |
| E7 | `ruin_puzzle.json` unit3 u3-p2 | 碎片「Do you have a pet? / No, I don't. / I like rabbits. / I have a fish.」前后自相矛盾（先说没有宠物，又说有一条鱼）。 | chunks 改为 ["Do you have a pet?","No, I don't.","I like rabbits."]，zh 改为「你有宠物吗？不，我没有。我喜欢兔子。」 | 内容错 |
| E8 | `unit1_transform.json` u01.tr003 | 题「把 Nice to meet you. 改成回应的话（加上 too）」只收 `Nice to meet you too.`；学生写 "Nice to meet you, too."（极常见）会被判错；解析还特意写「前面不加逗号」。 | accepted 增加 `"Nice to meet you, too."`；解析改为「回应用 Nice to meet you too.，too 放在最后（逗号可有可无）」 | 漏收答案（误判） |
| E9 | `unit2_transform.json` u02.tr002 | 题干「Nice to meet you, ____.（填一个词）」自带逗号，与 U1 tr003 解析「前面不加逗号」互相矛盾；accepted 含 `too` 与整句，但整句不含逗号版本。 | 题干改为「把 Nice to meet you. 改成回应：Nice to meet you ____.（填一个词）」；accepted 保留 `too`、`Nice to meet you too.`，增加 `Nice to meet you, too.` | 文案 + 漏收 |
| E10 | transform：u01.tr002、u01.tr005、u02.tr004、u03.tr001、u03.tr002 | `judge_transform.dart` 的 `_norm` 只做小写、空白、句末标点，**不处理弯引号 ’ 与 "It is/I am" 展开**。手机输入法常把 ' 自动变 ’，学生答对也判错。 | 数据侧补 accepted：tr002(U1) 加 `I’m Wu Binbin`、`I am Wu Binbin`；tr005(U1) 加 `It’s OK`、`It is OK`；tr004(U2) 加 `No, it’s my dad`、`No, it is my dad`；tr001(U3) 加 `It’s a cat`、`It is a cat`；tr002(U3) 加 `It’s an elephant`、`It is an elephant`。更好的办法是在 `_norm` 里把 ’ 统一成 '（apps/english/lib，非本块范围，建议英语开发泳道改） | 漏收答案（误判，系统性） |
| E11 | `guess_sort.json` unit1 u1-s1 的 hint | ① hand：「hand 手是手上的部位。」同义反复；② arm：「arm 手臂是手上的部位。」错（手臂不是手上的部位）；③ ear：「ear 耳朵长在脸上。」耳朵长在头的两侧，组名「脸上」不准。 | hand→「hand 是手，长在手臂的末端。」；arm→「arm 是手臂，连着手和肩膀。」；ear→「ear 耳朵长在头的两侧。」；组 face 的 label「脸上」→「头和脸上」 | 文案 |
| E12 | `unit2_listen_choose.json` u02.lc010 | 解析「I have a baby sister. 是我有一个婴儿妹妹」，「婴儿妹妹」不通顺；教材 baby sister 即「小妹妹」。 | 解析改为「baby 是婴儿；baby sister 是小妹妹。」 | 文案 |
| E13 | `ruin_puzzle.json` unit1 u1-p3 | 碎片「I smile. / I listen. / I help. / I share.」四句任意顺序都通顺，但判定按固定顺序，**排对也可能被判错（第二个正确）**。 | 换成有先后的段落：chunks ["Oh no!","It's OK.","We can share.","Thank you."]，zh「糟糕！没关系。我们可以分享。谢谢。」（教材 p7 情景，顺序唯一） | 第二个正确（顺序不唯一） |
| E14 | `ruin_puzzle.json` unit2 u2-p3 | 「I have a big family. / I have a brother. / I have a sister.」后两句可互换；zh 里 brother=哥哥、sister=妹妹，与 sentence_tap 的 sister=姐姐不一致。 | 换成教材 p19 的问答：chunks ["Is this your sister?","No, it's my cousin.","Is that your brother?","Yes, it is."]，zh「这是你的姐姐（妹妹）吗？不，是我的堂（表）亲。那是你的哥哥（弟弟）吗？是的。」 | 第二个正确 + 文案 |
| E15 | `unit1_choose.json` u01.ch034（及 ch032） | 「Wave your arm. 配哪个词」选项 Bye!/Hello!/Smile!——挥手也可配 Hello!（教材 Wave your hand 配的正是 Hello!），题干没交代「按课本 Listen and do 的搭配」，只有死记才唯一。ch032 的 Hello!/Hi! 同理。 | 四题（ch031–034）题干统一加前缀「按课本 Let's learn 后的 Listen and do，」；ch034 选项 B 的 `Hello!` 改为 `Listen!` | 第二个正确（风险） |
| E16 | `unit3_choose.json` u03.ch006 | 选项 C「It's the elephant.」语法上也可说，且解析只说「整句记住」，不是明确的错项。 | C 改为「It's elephant.」（缺冠词，明显错误） | 第二个可能对 |
| E17 | `unit2_complete_dialogue.json` u02.cd007 | 「A: Is this your sister?\nB: ____」选项 C「This is my sister.」作为回答也说得通。 | C 改为「No, it's my sister.」（自相矛盾，明显错） | 第二个可能对 |
| E18 | 近似重复题 | `unit2_choose` ch017 与 ch018（都考 small=小的/small family）；ch019 与 ch020（They love each other.，几乎同题）；`unit3_complete_dialogue` cd001 与 cd008（题干完全相同，只换 dog/tiger）；`unit3_listen_choose` lc006 与 lc016（同音频同题干）；`unit3_choose` ch005 与 ch012（What's this? 答 It's a ___，tiger/panda）；`unit1_choose` ch025 与 ch028（都问 Point to your mouth）；`unit2_complete_dialogue` cd001 与 cd006（仅 aunt/uncle 不同）、cd003 与 cd007（同一问答） | 每组删其一或换考点：ch018→「big family 是什么意思」；ch020→「love 是什么意思」；cd008→改成 What's that? 的远指；lc016→改听 `Yes, I do.` 的反问；ch012→考 It's an animal/monkey 的另一动物；ch028→考 hand/arm 的另一个指令；cd006→改成 `This is my cousin.`；cd007→改考 `No, it's my ___.` | 重复题 |
| E19 | 释义不一致 | `unit2_listen_choose` lc008「brother 是兄弟」、lc012「sister=姐妹」（词表是「哥哥；弟弟」「姐姐；妹妹」）；`sentence_tap`/`read_along_score` u2-s2/u2-r2「sister=姐姐」；`ruin_puzzle` u2-p2 zh「不，她是我的表姐」（cousin 不分性别，原句也没有「她」） | lc008 选项/解析写「哥哥或弟弟」；lc012 写「姐姐或妹妹」；u2-s2/u2-r2 的 zh 改为「这是我的姐姐（妹妹）。」；u2-p2 zh 改为「不，是我的堂（表）亲。」 | 文案 |
| E20 | `dialogue_play.json` unit2 scene1「到同学家做客」step2 | 角色「你是客人」，Mike（主人）却问客人「Is that your brother?」，客人答「No, it's my cousin.」+ result「表哥笑着挥了挥手」，情景逻辑不通且与 scene2 step1 重复。 | step2 的 speaker 改为 "Sarah"（客人问），role 改为「你是 Mike」，对话 line 与选项不变；result「表哥」改为「堂（表）亲笑着挥了挥手」 | 文案 |

## 3) 待对课本

| # | 题号 | 疑点 | 需要查的页/内容 |
|---|---|---|---|
| T1 | `unit1_choose` u01.ch019；学页 u1-e check「交友思维导图中间写哪个词？friend」 | 教材 U1 p10 Project 只能确认是 "Make a mind map of making friends"，**中间写哪个词无原页文字**；产品认定为 friend | U1 p10–11 Project 思维导图示例图（中心词是否为 friend / friends） |
| T2 | `unit1_choose` u01.ch020、`unit3_choose` u03.ch028；学页 u1-e、u2-d、u3-d 的「会的就画星」 | 教材 Self-check 英文是四条 "I can…"，**「画星/画颗星」的做法没有在原页文字里找到** | U1 p11、U2 p23、U3 p35 Self-check 栏是否有星标/涂色格 |
| T3 | `unit2_choose` u02.ch015「家庭树中间画谁？自己」；学页 u2-d | p22 文字：「Complete the family tree… E me」，只知道 me 是树上的一格 E，**是否居中无法确定** | U2 p22–23 家庭树示意图 me 的位置；若不在中间，题改为「家庭树里哪一格是自己 me」 |
| T4 | `unit3_choose` u03.ch025、u03.ch027、u03.ch028；学页 u3-d | U3 p34–35（Project 动物图画书、Self-check）无原页文字：「一页画一只动物，再写一句话」和「Self-check 要检查 What's this? 与 Do you have a pet?」均无依据 | U3 p34 Project 步骤；p35 Self-check 四条原句（对照 U1 p11 "I can…" 的写法） |
| T5 | `unit3_choose` u03.ch016、`unit3_judge_passage` jp007、`unit3_transform` tr007（stem「单脚跳」）；学页 u3-a、卡片 | 教材 p29 歌谣是 "Hop, hop, hop like a rabbit"，兔子 hop 是双脚蹦跳，不是「单脚跳」；教材附录 4 总词表（p86–88）对 hop 的中文释义未见 | 附录 4 hop 的释义。若教材写「蹦跳/跳」，则 ch016 答案文字、jp007 选项 B、tr007 stem、学页「Hop! 单脚跳」统一改为「蹦跳」 |
| T6 | `learn/pep/letters.json` u1-letters 例词 | 产品 B 的例词是 ["bag","bed"]，bag 在 A、B 里各出现一次；`textbook-alignment/english.md` 记教材 p6 例词为 apple、bag、bed、Bob、cat、can、dog、sad（Bob 在 B 组） | U1 p6 Letters and sounds 的例词配对，B 应为 bed、Bob |
| T7 | `unit1_choose` u01.ch021–034、learn u1-d、`listen_place.json` unit1 | U1 p4–5 无原页文字；5 条指令（Wave your hand / Look into my eyes / Point to your ear / Point to your mouth / Wave your arm）与应答词（Hello!/Hi!/Listen!/Smile!/Bye!）只引自 `textbook-alignment/recount-5/6` 的人工对照；listen_place 的 "Point to your eye."、"Wave your hand/arm." 中，**"Point to your eye." 不在上述 5 条里**（教材是 Look into my eyes.） | U1 p5 Listen and do 逐条核对；若无 "Point to your eye."，该条改为 "Look into my eyes." |

## 4) 超纲或不符本课

| # | 位置 | 问题 | 建议 |
|---|---|---|---|
| S1 | `sentence_tap.json` u1-s5「How are you?」、u1-s6「How do you do?」；`read_along_score.json` u1-r5、u1-r6 | 这两句在教材 **U2 p17 chant**（"How are you?" "How do you do?"），不是 U1 内容；放进 U1 句子游戏，属单元错位 | 从 U1 删除，移到 U2 的 sentence_tap/read_along_score；U1 补教材 p4–5 的 "My name is ___."、"Hello!"、"Bye!"（p5 指令里的句子） |
| S2 | `unit1_complete_dialogue` u01.cd006「A: Here is a cake for you.」 | cake 是 U6 词（p69）；"Here is a… for you" 不在 U1 | 改为「A: Thank you!\nB: ____」或用 U1 内的情景（「A: We can share.\nB: ____」选项 Thank you./Oh no!/Bye!） |
| S3 | u01.cd004「needs」、u01.jp005「I need help.」、`cards/unit1.json` 句型卡例句「Oh no! I need help.」 | need 是 U4 词（p43 "The school gardens need help."） | 改为「Oh no! My pencil!」或「Oh no! Help!」；`I need help` 全部换成 `Help!` |
| S4 | u01.cd005「A: Oh no! Sorry!」；附录 1 s1「Sorry.」选项 | Sorry 不在整册词表（教材 U1 p7 只有 Oh no!/It's OK./We can share./Thank you.） | cd005 stem 去掉 Sorry!，只留「A: Oh no!」；附录选项 Sorry. 换成 Thank you. 之外的本册词（如 Hi.） |
| S5 | u01.ch014「bus 公共汽车 / red 红色」选项 | bus 属 U5 语音、red 属 U3；对 U1 学生是不相干的非本课词 | 选项换为 U1 词：`share 分享`、`hand 手`、`eye 眼睛` 之外的干扰项，如「B.arm 手臂 / C.mouth 嘴」（答案 A 仍是 help 帮忙） |
| S6 | u03.ch022「兔子跑得很快 It's fast.」、u03.ch024「小老鼠很小 It's small.」；`reading_time.json` u3「I see a fast tiger.」；`cards/unit3.json`「The tiger is fast.」 | 教材 p33 Start to read 的搭配是 giraffe–tall、**lion–fast**、elephant–big、**fish–small**；产品把 fast 配 rabbit/tiger、small 配老鼠，且阅读篇用了教材没有的 "I see a ___." 句型 | ch022 改为「狮子跑得很快，可以说 It's ___.（lion）」；ch024 改为「小鱼很小，可以说 It's ___.（fish）」；阅读篇 "I see a …" 改成 "It's a panda. It's cute." 的教材句型，"fast tiger" 改为 "fast lion" |
| S7 | `appendix.json` appendix5 e4「Do you like ___?」标 Unit 3 | 该句型是 **Unit 4 p40**（Do you like apples?），挂在 U3 下，U3 学生会看到 U4 内容 | 把 e4 的 unit 改为 Unit 4（交给 U4–6 泳道一并处理） |
| S8 | `unit1_judge_passage` jp002、`unit3_judge_passage` jp004 的人名 Sam | 教材人物是 Sarah、Mike、Chen Jie、Wu Binbin、Miss White、Guo Wei（p28 调查表）、Zoom、Zip；Sam 不在教材 | Sam 改为 Wu Binbin（jp004 对话「Mike: Do you have a dog?\nWu Binbin: No, I don't. I have a cat.」，问句里 Sam 同改） |
| S9 | `cards/unit3.json`「Come in, please.」；`cards/unit2.json` have 词卡「I have a pen.」 | please 是 U6 p68（That's ten yuan, please.）；pen 只在 U4 语音出现 | 改为「Come in.」；「I have a brother.」 |

## 5) 统计汇总

- 共核对 **340** 题/条（题库 186 + 学页小检查 14 + 游戏/字母/阅读/附录 140；另读卡片例句等 91 条不计）。
- 确认错：**20** 条记录（E1–E20，涉及约 45 道题/条；其中答案或内容错 7：E1–E4、E6–E7、E11 里的 arm hint；误判风险 3：E8–E10；第二个正确风险 5：E13–E17）。
- 待对课本：**7** 条（T1–T7）。
- 超纲或不符本课：**9** 条（S1–S9）。
- 位置分布：洗牌后无单一位置占比超过 38%（3 选项题 50/50/50），无「答案总在同一处」问题；整段课文原句：无。
