# 英语（人教版 PEP·三年级上册）知识点覆盖第六次统计（main 67fd808f7，只读；2026-12-24）

# 摘要

| 总数（63 条清单） | 全覆盖（有学且≥2 练） | 部分 | 缺 | 上次（63/63 清单） |
|---|---|---|---|---|
| 63 | **63** | **0** | **0** | 63 / 0 / 0（总数没变，清单未再修正） |

1. **总数/全覆盖/部分/缺（上次→现在）**：按 0085 口径、63 条清单：**63/0/0 → 63/0/0**（沿用最初 60 条：60/0/0 → 60/0/0）。学生在 app 里实际点得到：63/0/0（单元页「字母与阅读」「复习与附录」两个按钮仍在，代码与 widget 测试在）。严格口径（清单里每个词句各至少 1 道练）：上次 63 全 → 现在 **62 全 / 1 部分**（U6 p68 Listen and chant 的 bee、wings、toes、eyes 四个词没有练；这条按 0085 算全，因为学页完整、有 2 题）。被游戏触及 39→40（+1 只是 U4 p43 新增点的判定，见 1.1）；被讲解脚本触及 全 10→12 / 至少一词 26→27；讲解片成片仍为零。
2. **最大缺口**：没有 0085 意义的缺口。剩下的是质量项：(a) 超出教材的残留——**非教材人名 Tom 7 处（unit1/2/3/5/6_judge_passage 共 7 题）、Ben 3 题（unit4_judge_passage）仍在**（EN-T-358 行文写了 Tom/Ben 却标「已完成」，上次报告说 0 是 grep 漏检，见第四节），另有 Fine, thank you./I'm fine.（题库 5 处、dialogue_play 1 处，U2 学页还在教这句）、Look at me!/Look at my dog!、eraser、X-ray 等教材没有的句词；(b) 选项排布：上次的两个洗牌缺口（dialogue_play 13/13 在第 1 项、Reading time 58%）**已兑现**，现在各题库最大位置占比 ≤45%，但按单元拆开的小库仍有 7 个 >50%；(c) 题库 361 题 validation 仍是 not_checked。
3. **无行负责的缺口 4 类**（均为质量项，0085 口径下为 0）：非教材句词残留（Fine/Look at/eraser/X-ray/Happy New Year 等）、U6 p68 chant 严格口径补练、小库选项位置与 data/unit3 a/an 点名、题库/卡/游戏 validation 核对。另有 2 项「行写了没兑现」（Tom/Ben；kp-map 的 I like pink）。建议新行 3 条（第三节）。

关键数字：总数 63；全 63 / 部分 0 / 缺 0；上次 63/0/0；无行负责缺口 4 类（质量项）+ 行写了没兑现 2 项；被游戏触及 40（上次 39）；讲解脚本 全 12 / 至少一词 27（上次 10 / 26）。

---

## 一 单元统计表（上次→现在）

判定同上次（0085）：至少一处学（learn/pep 学页、cards 词卡、explain_manifest 讲解、letters/reading/appendix 数据）加至少两道练（题库题、字母页听首音/读词、Reading time 题、appendix.json 练习题）；该条词句全部在学里出现，且被练到的词句不少于一半才算「全」。脚本沿用上次的 /tmp/w7（拷贝为 /tmp/w8，只改了清单：补回 U4 p43「The school gardens need help.」、U6 p68「Listen and chant」、U6 p69「odd/even」3 点，凑成 63）。U5 p57 的「yellow + red」脚本判部分，人工核对为全（学页 u5-b、题 ch026–ch029），与上次处理一致。

### 1.1 知识点覆盖

| 单元 | 总数 | 全 | 部分 | 缺 | 上次（全/部分/缺） | 变化 | 被游戏触及 | 被讲解脚本触及（全/至少一词） |
|---|---|---|---|---|---|---|---|---|
| U1 Making friends | 10 | 10 | 0 | 0 | 10/0/0 | 0 | 7（上次 7） | 2 / 5（上次 2/5） |
| U2 Different families | 9 | 9 | 0 | 0 | 9/0/0 | 0 | 6（6） | 1 / 3（1/3） |
| U3 Our animal friends | 9 | 9 | 0 | 0 | 9/0/0 | 0 | 6（6） | 1 / 4（1/4） |
| U4 Plants around us | 11 | 11 | 0 | 0 | 11/0/0 | 0 | 8（上次 7） | 4 / 6（上次 2/5） |
| U5 The colourful world | 10 | 10 | 0 | 0 | 10/0/0 | 0 | 7（7） | 2 / 4（2/4） |
| U6 Useful numbers | 10 | 10 | 0 | 0 | 10/0/0 | 0 | 6（6） | 2 / 5（2/5） |
| Revision 与附录 | 4 | 4 | 0 | 0 | 4/0/0 | 0 | 0 | 0 / 0 |
| **合计** | **63** | **63** | **0** | **0** | **63/0/0** | **0** | **40**（上次 39） | **12 / 27**（上次 10 / 26） |

说明：
- U4 的游戏与讲解数字增加，来自 EN-T-364 把「The school gardens need help.」补进 explain_manifest u4-b（git diff 31f561316..HEAD 可见）和 p43 新点被题库类游戏触及；游戏触及用的是词句字符串匹配，p43 新点的判定词与上次手工设定可能略不同，净变化以「+1」为限，不当作新增内容。
- 按沿用的最初 60 条清单：60/0/0（上次 60/0/0）。

### 1.2 其他口径

| 口径 | 全/部分/缺 | 上次 |
|---|---|---|
| 学生在 app 里实际能学到（可达） | 63/0/0 | 63/0/0 |
| 严格（每个词句各 ≥1 练） | 62 全 / 1 部分（U6 p68 chant：bee、wings、toes、eyes 无练） | 63 全 |
| 单词级（附录 3 单元词表 106 词） | 每词都在学里；104 词 ≥2 道练，father、them 只有 1 道练（所在知识点合计仍 ≥2 练，不影响判定） | 未做 |
| kp-map 自带状态 | 63 点全 covered；7 个 backMatter 登记 | 59 covered / 4 gap |

kp-map 完整性抽查：教材附录 3 的 106 个单元词，逐词对照 kp-map terms，**全部在内**；kp-map 63 点的英文 terms 逐词对教材文本，只有 U5 p55 的「I like pink」不在原文（教材是 I like red and pink.，该点 terms 里已有原句，仍多留了 I like pink）；7 个 Project 名的中文称呼（思维导图、家庭树、图画书、纸花园、翻翻书、生日卡等）是中文，对不到英文教材文本，按教材板块名核对未核到页图。每单元至少 1 条、合计抽查超过 10 条（U1 p5 Listen and do、p4、U2 p19、U3 p31、p33、U4 p43、p44、U5 p52、p55、p56、U6 p64、p68、p69，均与 /tmp/tb/english.txt 对上）。

### 1.3 讲解片（单列，不与上表混算）

| 类别 | 现状 | 覆盖 |
|---|---|---|
| explain_manifest | 18 课脚本；u1-b、u1-c、u3-a 三条 clips 的 videoPath 全空，scriptPath（learn/en-u1-b-greeting-scene.script.md 等）文件仍不存在（全仓搜不到） | 有脚本文本，无成片；U2–U6 无成片 |
| 概念动画 | U1 现 5 个（001、003、004、005、006 配音 json 在 docs/data）；002「告别」已撤销（配音 json 已删，docs/product/english-u1-concept-anim-002.md 标「已撤销」留档，concept_animation_002.dart 只剩复用的校验函数） | 有脚本；U2–U6 为零 |
| scripts/assets/film_directions.json | 方向文件，无脚本无成片 | 不计 |

---

## 二 缺口清单（带负责 WBS 行）

0085 口径：**没有缺或部分**（0 条）。下列为实测发现的质量/对应性项。WBS 行号 = docs/planning/wbs-english.md 文件行号，行状态只用来找行。无行「在做」的英语行（EN-T-335、EN-T-358 现都标已完成；开放 PR 是否仍有在途英语 PR，本次未查 gh，未核）。

| # | 单元/页 | 项 | 问题（实测） | 负责行 |
|---|---|---|---|---|
| Q1 | U6 p68 | Listen and chant 严格口径 | 学页 u6-c（unit6.json 第 162 行）child/spider/bee 的 legs、toes、eyes、wings 完整且与教材歌谣一致；题库 unit6_choose 两题只考 spider 的腿、child 的腿。bee、wings、toes、eyes 无练。0085 按「≥2 练」算全 | EN-T-364 L396 行文要求「至少 2 题」，已兑现；严格口径**无行** |
| Q2 | U1–U6 | 非教材人名 Tom、Ben | Tom 7 题：unit1/2/3（3 处）/5/6_judge_passage；Ben 3 题：unit4_judge_passage（教材没有这两个名字）。上次报告写「全仓 0（按词边界匹配）」，因为这些名字在 JSON 里紧跟 `\n`，grep -w 漏检；用解析后的字符串复核才发现 | EN-T-358 L390 行文写了「Tom 18、Ben 14」改教材角色，状态标已完成——**行写了没兑现（部分兑现）** |
| Q3 | 多处 | 教材没有的句词 | Fine, thank you./I'm fine.（unit2_choose 2、unit3_choose 2、unit5_choose 1、dialogue_play 1，U2 学页 u2-d 与 keyPoints 还在教「回答 Fine, thank you.」，教材 U2 p17 只有 How are you? 一问，全书无 fine）；Look at me!（cards/unit2）、Look at my dog!（unit3_complete_dialogue）；I have no eraser（unit1_complete_dialogue）；X-ray（letters.json u6 听首音，教材 X 页只有 box six）；Happy New Year.（appendix1 练习的干扰项）；Miss Li（cards/unit3）、kind/funny/pear（cards/unit2、unit3、reading_time） | **无行**（EN-T-345 L380 只清了 U5 的 Look at the ___；EN-T-358 只列了人名、音频、词图） |
| Q4 | U3 p32 | a/an 规则残留 | 学页、explain u3-b、分拣篮、cards g-an 的规则演示已清；仍在：data/pep/unit3.json 的 k002 名称「元音开头的词前用 an」（被 explain_manifest 的 knowledgePoints 引用）、cards/unit3.json 第 196 行「说大象时用 an」、explain 文字「It's a / an ___.」 | EN-T-368 L400 只写 learn/pep/unit3.json 与 explain 的篮子演示；data/unit3 的点名**无行**（影响很小） |
| Q5 | kp-map | U5 p55 terms 仍含「I like pink」 | EN-T-370 已把 4 条假 gap 清为 covered（63 点全 covered），但 I like pink 仍在 terms | EN-T-370 L402 行文写了改原句，**行写了没兑现一半**（原句已在，旧写法没删） |
| Q6 | 题库 | 按单元拆开的小库位置 >50% | 见第五节：choose unit4 60%、listen_choose unit4 70%、complete_dialogue unit1 57%、unit3 57%、unit6 71%、judge_passage unit1 80%、unit5 60% | EN-T-362 L394、EN-T-366 L398 管全库占比（已兑现，全库 ≤45%）；按单元拆开**无行**，题少偶然偏差，低优先 |
| Q7 | 全库 | validation 仍 not_checked | 题库 361 题（占全部）、cards 6 个文件、index.json 6、各游戏数据文件各 1 | EN-T-348 L407 只管 data/pep/unit1–6.json，**无行** |
| Q8 | story_open | 原创故事开场 | 6 个 story_open_u*.json 是自写情节，含 Tuantuan、Ayuan、Xiaoli（教材没有） | 总监待定，无行 |
| Q9 | 讲解片 | u1-b、u1-c、u3-a 三条 clips 的脚本文件不存在 | manifest 登记了 scriptPath，仓库里没有文件，videoPath 全空 | **无行**（不属 0085 缺口，属讲解片） |

### 第六次要核实的上批补行（逐条查产品）

| 行 | 宣称补的内容 | 实测 |
|---|---|---|
| EN-T-364 L396（#5704、#5718、#5720，已完成） | U6 p68 学页/cards/题库按教材歌谣改，删小狗腿数题；U4 p43 句补进 explain_manifest u4-b；U1 p5 五条指令与 Hello!/Hi!/Listen!/Smile!/Bye! 对应 | **属实**：unit6.json u6-c 现为 child/spider/bee（与教材 p68 歌谣对上，我对照了教材文本）；题库 unit6_choose 两题改为 spider、child，dog 题不再有；explain_manifest u4-b 的 what 首句是 The school gardens need help.；unit1.json 第 162 行逐条对应（Wave your hand–Hello!、Look into my eyes–Hi!、Point to your ear–Listen!、Point to your mouth–Smile!、Wave your arm–Bye!），与教材第 218–222 行一致；题库 ch031–ch034 四题各问一条 |
| EN-T-366 L398（#5706、#5711，已完成） | dialogue_play 选择按种子洗牌；Reading time 位置 ≤50%；unit_loader 闯关词义题按词 id 洗牌；option_shuffle_test 补 complete_dialogue、judge_passage、学页检查、appendix、reading_time 断言 | **属实**：dialogue_play_adapter.dart:36 用 shuffleOptions（salt 6）；unit_loader.dart:163 同；option_shuffle_test.dart 现有 dialogue_play、Reading time、complete_dialogue/judge_passage、学页检查、appendix 的断言。复算结果见第五节：dialogue_play 38/38/23，Reading time 最大 42%，闯关词义题 26/23/24/26 |
| EN-T-368 L400（#5701、#5731、#5733、#5738、#5740、#5743，已完成） | letters web、Today、附录 2 的 ink/jam/nose/umbrella/window 换教材词；8 个孤儿音频删；unit3 学页与 explain u3-b 的 a/an 篮删；概念动画 002 Goodbye；film_directions U4 tall/short | **基本属实**：web、Today、ink、jam、nose、umbrella、window 全仓 0；bye-too、hello-brother、it-s-an-fish、look-at-the-* 文件已不在（goodbye.wav 还在，但 Revision/附录用到 Goodbye!，教材 p77 有，不算孤儿）；u3-b 现为 It's an elephant. 问答演示；概念动画 002 的配音 json 已删；film_directions 约第 65 行 tall、fast 属 U3 p33（教材词），U4 的 tall/short 没了。**没清干净的见 Q4（data/unit3 点名）；X-ray（Q3）不在该行名单内** |
| EN-T-370 L402（#5682、#5739，已完成） | cards 与 explain 也计「学」；合写拆开；4 个假 gap 变 covered；I like pink 改原句 | **大部分属实**：kp-map 63 点全 covered、无 gap；I like pink 仍在 terms（Q5） |
| EN-T-372 L404（#5765，已完成） | 洗牌接入共通件 shuffleChoiceOptions（Web/VM 一致）；加 Web 平台位置占比测试 | **属实**：lib/domain/option_shuffle.dart 现在只是对 package:shared/question/choice_shuffle.dart 的包装；test/option_shuffle_web_test.dart 存在（@TestOn('vm || browser')，2000 个合成题 id，各位置 ≤40%）。注意该 Web 测试用合成 id，没有读真实题库——真实题库的 Web 分布未测，只靠共通件整数运算一致的设计和 shared 的向量测试 |
| EN-T-358 L390（多个 PR，现标已完成） | 题面非教材人名改教材角色（Tom 18、Ben 14 等）、音频、12 张词图、concept anim 002、film_directions、a/an、灯灯 | **部分兑现**：Amy、Mia、Lily、灯灯在 learn/data 已 0；12 张词图与 stand_up 已删（art/pep/words 160 张，逐个文件名对教材文本，只有 oclock 因拼写不同）；音频非教材名类已清，剩的 don-t/isn-t/o-clock 是缩写分词误报，另有 fine-thank-you、i-m-fine（Q3）；**Tom 7、Ben 3 仍在（Q2）**；isn't 在题库已 0 |

---

## 三 无行负责缺口与建议新行

建议新行 3 条（各配审核行，只限教材知识点与对应质量收口；均不是 0085 的缺/部分）：

1. **非教材人名与句词清理（Q2、Q3、Q4）**：题库 unit1/2/3/5/6_judge_passage 里的 Tom（7 题）、unit4_judge_passage 的 Ben（3 题）换成教材角色（Sarah、Mike、Chen Jie、Wu Binbin 等）；删/换 Fine, thank you. 与 I'm fine.（unit2_choose、unit3_choose、unit5_choose、dialogue_play.json 与 U2 学页 u2-d 的教学句；U2 p17 只教 How do you do?/How are you? 的问法，回答放教材已有句）；cards/unit2 的 Look at me!、unit3_complete_dialogue 的 Look at my dog!、unit1_complete_dialogue 的 eraser、letters.json u6 的 X-ray（换教材 X 页的 box、six）、appendix1 的 Happy New Year. 干扰项、cards/unit3 的 Miss Li 与 kind/funny/pear 的例句换教材词；data/pep/unit3.json k002 名称与 cards/unit3 第 196 行去掉元音规则说法，同步 explain_manifest 的 knowledgePoints 引用。
2. **U6 p68 chant 严格口径补练（Q1）与 kp-map 收口（Q5）**：unit6_choose（或新增 unit6 题）补 bee 的 wings/legs、spider 的 eyes、child 的 toes 各 1 题，使 chant 里每个词都有练；docs/data/english-pep-g3a-lesson-kp-map.json 的 U5 p55 terms 删「I like pink」，保留原句 I like red and pink.，并让 pep_lesson_kp_map_test.dart 对 terms 逐词做「在教材文本中」的断言（教材文本不进仓库，可用词表白名单）。
3. **题库 validation 核对与小库位置收口（Q6、Q7）**：question_bank 361 题、cards 6、index 6、各游戏数据文件的 validation 对照教材逐课核对后改「已核对」；unit4_choose 60%、unit4_listen_choose 70%、unit1_judge_passage 80% 等按单元拆开的小库，选项种子加盐或补题使每个单元文件最大位置 ≤50%，并在 option_shuffle_test.dart 补「每个单元文件」的占比断言（现只断言全库）。

不新开行的项：Q8 原创故事开场（总监定）、Q9 讲解片缺脚本文件（不属覆盖）、Web 实跑（需要 Chrome 测试环境，由 EN-T-372 的测试负责）。

---

## 四 超出项复核（上次列的残留逐条）

| # | 上次的残留 | 现状 | 依据 |
|---|---|---|---|
| 1 | 非教材人名与灯灯：题库 isn't 1 处、灯灯 26 处（learn）+3 处（story_open） | **部分清理**：isn't 已 0；灯灯在 learn、data 全仓 0（改教材角色 Mike）；Amy、Mia、Lily 0；**Tom 7、Ben 3 仍在**（上次报告写 0，是 `\n` 紧跟名字导致 grep -w 漏检；这次用解析后的 JSON 字符串匹配）；story_open_u1 的 Tuantuan、Ayuan、Xiaoli 是原创故事角色 | 解析 JSON 后匹配词边界 |
| 2 | 孤儿音频 8 个：bye-too、goodbye、hello-brother、it-s-an-fish、look-at-the-flower/grass/orange/tree | **已清理**（7 个文件已不在目录；goodbye.wav 在，Revision 与附录用 Goodbye!，教材 p77 有，不算超出）。仍在：fine-thank-you.wav、i-m-fine.wav 是教材没有的句（Q3）；缩写文件名（don-t、isn-t、no-it-is-not、no-it-s-not）对应的词句在题库里是 No, it is not.、No, it's not.（教材没有）；isn-t.wav、don-t.wav 只是缩写文件名，对应词在教材里有。audio_index.json 不再指向缺失文件的普通项，slow/ 目录的 index 项指向 slow/ 子目录，是另一个目录 | assets/audio 与 audio_index.json |
| 3 | 12 张非教材词图（buy、face、foot、hair、her、moon、mouse、nose、star、tomorrow、want、stand_up） | **已清理**（12 张全不在；art/pep/words 160 张文件名逐个对教材文本，无非教材词） | 文件列表 |
| 4 | 概念动画 002 的 Goodbye | **已清理**：配音 json 已删，U1 概念动画剩 5 个；docs/product/…-002.md 标「已撤销」留档；explainer-coverage-u1.md 的「Goodbye 不讲」与现状一致 | 文件 |
| 5 | film_directions U4 的 tall/short | **已清理**（U4 没有；现存的 tall 在 U3 p33，教材词） | grep |
| 6 | a/an 规则：cards g-an、explain u3-b、learn unit3 第 95/127 行 | **大部分清理**：cards g-an 为整句，explain u3-b 为问答演示，学页与分拣篮的规则讲解已无；**残留**：data/pep/unit3.json k002 名称「元音开头的词前用 an」、cards 第 196 行「说大象时用 an」、explain 文字「a / an」（Q4） | grep |
| 7 | cards/unit3「I see a panda at the zoo.」 | **已清理**（0 处） | grep |
| 8 | validation: not_checked | **仍在**：题库 361 题、cards 6、index 6、游戏数据各 1（Q7）；data/pep/unit1–6.json 已核对 | grep |
| 9 | 原创故事开场 story_open（6 个） | **仍在**（待总监定，Q8） | 文件 |
| 10 | 自编例词：letters 的 ray、web；reading_time 的 her、pear、story、today；appendix 2 的 ink、jam、nose、umbrella、window | **大部分清理**：web、Today、ink、jam、nose、umbrella、window 全仓 0，letters 的 ray 由 X-ray 取代仍在 u6 听首音；reading_time 的 her、story、pear 仍在 | 逐词对教材 |

小结：10 项里已清理 5（2、3、4、5、7），大部分/部分清理 3（1、6、10），仍在 2（8、9）。另新增发现 Q3（Fine/Look at/eraser/X-ray/Happy New Year/kind/funny/Miss Li）、Q2 的 Tom/Ben 复现。

---

## 五 未核与口径说明

### 5.1 选项位置（对本科所有选择题的运行时顺序）

方法：Dart SDK 这次不在 /tmp/dl7（sdk 目录是空的，没有 dart 命令），所以**没有用 Dart 实跑**。我用 Python 照搬 packages/shared/lib/question/choice_shuffle.dart 的算法（FNV-1a 种子 + splitmix32 + Fisher–Yates，全是 32 位整数运算），按 apps/english 里各调用点的种子（题 id、「学页文字|prompt」、附录 stem 加 salt 1、阅读 `rt|篇 id|题`、字母页 word、dialogue_play 的 `a<单元>|<场景标题>|<步序号>|<台词>` 加 salt 6、闯关词义题 `w-词`/`wz-词`）重算。移植的正确性用 packages/shared/test/question/choice_shuffle_test.dart 里的 3 个固定向量验证：q-1→[2,0,1,3]、math-3.1.2-07→[1,2,0,3]、语文-阅读-12→[0,1,3,2]，三个全对上。Web 与 VM 序列一致性靠共通件设计（高低 16 位拆乘，每步乘积 <2^48）和 shared 的向量测试，**没有在 Chrome 实跑**。

| 组 | 题数 | 源顺序答案位置 第1/2/3/4 项 % | 运行时洗牌后 第1/2/3/4 项 % | 最大位置占比 | 上次最大 |
|---|---|---|---|---|---|
| 题库 choose | 186 | 76/19/4/0 | 37/32/32/0 | 37% | 35% |
| 题库 listen_choose | 71 | 97/3/0/0 | 30/37/34/0 | 37% | 41% |
| 题库 complete_dialogue | 36 | 100/0/0/0 | 42/33/25/0 | 42% | 39% |
| 题库 judge_passage | 33 | 100/0/0/0 | 12/45/18/24 | 45% | 39% |
| 学页小检查 unit1–6 | 26 | 96/0/4/0 | 23/35/42/0 | 42% | 38% |
| 附录/Revision 练习 | 51 | 76/12/12/0 | 35/29/35/0 | 35% | 41% |
| Reading time | 12 | 100/0/0/0 | 25/42/33/0 | 42% | **58%** |
| 字母页听首音 | 26 | 各 23% | 31/27/12/23 | 31% | 35% |
| dialogue_play（对话演练） | 13 | 100/0/0/0 | 38/38/23/0 | 38% | **100%** |
| 闯关词义题 unit_loader | 216 | 100/0/0/0（词序号 %4 轮换前为 0,1,2,3 循环） | 26/23/24/26 | 26% | 轮换可预测 |

结论：**没有位置 >50% 的整库/整页**；上次点名的两处（dialogue_play 13/13 在第 1 项、Reading time 58%）都已兑现。仍有 7 个按单元拆开的小库最大位置 >50%（≥4 题）：choose unit4（30 题）60%；listen_choose unit4（10 题）70%；complete_dialogue unit1（7 题）57%、unit3 57%、unit6 71%；judge_passage unit1（5 题）80%、unit5 60%——除 unit4_choose（30 题）外样本很小。上次列的另几个单元库（unit2_choose 57%、unit2_judge 60%、unit4_complete 75% 等）这次重算没有超 50%，因为共通件换了随机序列，个别小库升降是偶然。

**未洗牌的页面/数据**：本科没有选择题页面绕开 shuffleOptions：choose、听选、补全对话、判断阅读、验收（acceptance_bank.dart:60）、学页检查（learn_script.dart:91）、附录（pep_appendix.dart:93）、字母页与 Reading time（pep_extras.dart）、dialogue_play（dialogue_play_adapter.dart:36）、闯关词义题（unit_loader.dart:163）都已接共通洗牌；看图认词（recognize_from_unit.dart）每次现生成并 Random 洗牌；listen_place 的 options 是待摆放物品池，不是单选。拖词、拼句、摆放、配对类是非选择题。

### 5.2 口径与限制

1. **清单粒度**：沿用上次 63 条（最初 60 条 + 清单修正 3 条：U4 p43「The school gardens need help.」、U6 p68 chant、U6 p69 odd/even）。本次没有新增清单修正；kp-map 63 点与 63 条清单是不同的切分，数字相同属巧合。
2. **kp-map 校对**：见 1.2（附录 3 的 106 个词全在 terms；63 点英文 terms 只有 I like pink 不在原文；中文 Project 称呼未核）。kp-map 的 study/practice 字段这次没采信，全部回到产品文件重算。
3. **启发式匹配**：词/句型关键词字符串匹配（含复数），命中不等于讲得对；词卡例句里顺带出现的词算「学」；未核答案正确性、音频内容、插画、游戏界面。游戏触及数用的是各游戏数据文件文本的词匹配，p43 新点的判定偏宽。
4. **界面可达性**读代码得出（lesson_list_page.dart 的 open-pep-extras 与 open-pep-appendix 按钮，pep_appendix_page_test.dart、pep_extras_test.dart），没有运行 app。
5. **练的口径**：题库题、letters/reading 的题、appendix.json 的练习；学页小检查不计。Project/Self-check 的题多是元题，按 0085 算练。
6. **页码**沿用「课本页 = PDF 页 − 5」，对照 /tmp/tb/english.txt 文本，没有逐页重看 PDF 图像；p5 应答词与 p68 歌谣的教材原文这次已再次对文本。
7. **在途 PR**：本次没有用 gh 查开放 PR，只看 main 上已合并内容；EN-T-335、EN-T-358 在 WBS 里现标已完成，未发现在途英语 PR（未核）。
8. 超出判定：Tom/Ben 等人名用「解析后的 JSON 字符串 + 词边界」匹配；非教材词用「产品英文词 vs 教材文本词表」的字符串比对，输出再人工挑选，教材外词不一定全部被发现（只比对了词形，同形异义、超出教材的整句语法没比）。教材附录 3 之外词（学页里的辅助词、人名）按教材文本整体词表判断，不是只比单元词表。
9. 未新增学生个人信息采集，无需法务复核事项。

**可保存为记忆的信息（来自本次读取，供主会话参考）**：英语统计脚本在 /tmp/w8（拷贝自 /tmp/w7，已补回 63 条清单），选项位置复算脚本 /tmp/w8/pos.py（Python 移植共通件，3 个向量验证过，不依赖 Dart SDK；/tmp/dl7/sdk 现为空）；grep -w 对 JSON 里 `\nName` 会漏检，人名类核查要先解析 JSON 再匹配。
