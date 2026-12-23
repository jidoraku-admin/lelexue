# 五科选择题选项排布审计（只读，2026-12-23，main 最新）

## 摘要
1. 运行时只有数学「单元题」（unit01_page 经 displayOptions，按题干确定性洗牌）和英语「看图认词」（recognize_from_unit，现生成现洗）真正打乱选项；语文、物理、化学、英语题库题（choose/听选/补全对话/判断/诊断/复习）以及数学学页检查全部按数据顺序显示，共通包 packages/shared 没有任何选项打乱工具（shuffle 只在 game_kit 的配对/拖拽/排序引擎里，不管选择题）。
2. 题库答案严重偏第 1 项：语文课后题 157/157=100%、教材点 89%、园地 78%；英语 choose 76%、听选 97%、补全对话/判断 100%；物理学页 100%、复习 66%；化学学页 93%、unit3/6/7 题库 100%；数学学页 92%。这些在未打乱的路径上，「不看题总点第一项」即可大面积拿分。
3. 语文 CH-112 核实为必修（未被打乱，且问题范围比 WBS 写的大）；另需补英语、物理、化学、数学学页四行（见第 4 节），改动只限选项排布，不动题意。

## 1. 运行时是否打乱（文件:行号证据）

| 科目 | 题型/入口 | 是否打乱 | 证据 |
|---|---|---|---|
| 共通 | ChoiceTile 仅渲染；无选项洗牌工具 | 否 | packages/shared/lib/widgets/lx_ui.dart（ChoiceTile）；shuffle 仅 game_kit/engines.dart:92,318,551（配对/拖拽/排序），question_query.dart:153 为抽题种子，不动选项 |
| 语文 | 课后题（CH-100） | 否 | entry.dart:1155 `buildTextbookPointChoiceConfig(l.group…)`；textbook_point_adapter.dart:59-82 按 `i.options` 顺序生成 GameItem，answer=`options[indexOf(answer)]`；ui/sentence_fill_page.dart:149-157 按序渲染 |
| 语文 | 教材点专练（字音/音序） | 否 | entry.dart:1059-1066 同一函数 |
| 语文 | 园地练习 | 否 | entry.dart:1105-1121 同一函数 |
| 语文 | 句中选词/迁移填空（unitN.json） | 否 | sentence_fill_adapter.dart:27-38 按 answerIndex 取 `options[answerIndex]`，无 shuffle |
| 语文 | 学页检查 / 阅读题 | 否 | ui/learn_page.dart:173-179；ui/reading_page.dart:153-157；domain/lesson_learn.dart:39,64 |
| 语文 | 部首选择、听写、配对、接龙 | 是（部首/听写/配对） | radical_pick_adapter.dart:28,69；dictation_session.dart:20；match_session.dart:19 |
| 数学 | 单元题（观察/应用/考场，含 unit02-07） | **是**，按题干种子确定性洗牌，仍按文本判定 | unit01/judge.dart:48-52 displayOptions；unit01_page.dart:449；judgeChoice 按文本比对 judge.dart:36-39；test/unit01_scripted_playtest_test.dart:350-361 断言位置分散 |
| 数学 | 学页检查（learn/unitNN.json） | 否 | learn/learn_page.dart:353-356 `c.options.indexed`；learn_data.dart:62-66 按 int 索引判定 |
| 数学 | 拼搭/长度等拖拽 | 是（shuffleSeed） | build/*_page.dart、build_judge.dart:104-134（非选择题） |
| 英语 | 看图认词 recognize | **是** | domain/recognize_from_unit.dart:15,28 `options…shuffle(rnd)` 后取 indexOf |
| 英语 | choose/听选/对话/阅读判断/寻宝/商店/诊断/复习/补救/首关 | 否 | domain/choose_question.dart:30-45、dialogue_question.dart:40-59、passage_question.dart:32-51、listen_choose_question.dart:34-50、data/acceptance_bank.dart:43-62 均按 answerIndex；ui/choose_card.dart:42-48、level_page.dart:371-380、review_hub_page.dart:221-226、diagnostic_page.dart:107-112、remediation_page.dart:115-121 按序渲染；整个 english/lib 的 shuffle 文件清单里没有这些 |
| 英语 | 学页检查/附录/阅读时间/首音 | 否 | domain/learn_script.dart:89；pep_appendix.dart:70；pep_extras.dart:80,104 |
| 英语 | 拖词、拼句、配对、UNO 等游戏 | 是（非选择题） | *_adapter.dart / *_round.dart 中 shuffle(seed) |
| 物理 | 全部选择题：学页、复习、六章 boss、应用、考场模板、template_checks | 否（只洗题序） | learn/learn_page.dart:224-239；review/review_page.dart:163-169,286-297；ch0X_boss_page.dart ChoiceTile（ch01:328、ch02:359、ch03:360、ch04:302、ch05:324、ch06:335）；choice_level_page.dart:226-232；templates/template_checks.dart:113-119 仅 `shuffle(rnd)` 题目，选项 283-296 按序；exam_logic.dart:115 按序 |
| 物理 | 排序类 shuffleSeed | 是（非选择题） | ch02_workshop_soundproof.dart:95 等 |
| 化学 | 测验、复习、学页检查、预测、现象 | 否 | slices/quiz_page.dart:258-263；review/review_page.dart:72-77；learn/learn_page.dart:237-243；experiment/prediction_page.dart:67-72；phenomenon/phenomenon_page.dart:88-93；整个 chemistry/lib 里 shuffle 只出现在 step_flow_adapter.dart:102-104 |
| 化学 | 配方 recipe | 部分：正确项位置随步骤序号轮换（index % n），可预测 | slices/recipe/recipe_page.dart:44-48 |
| 化学 | 步骤流、排序 | 是（非选择题） | step_flow_adapter.dart:102-104；sort_loader/build_loader shuffleSeed |

判定：未打乱的路径都用「索引」或「按文本找索引」判定（语文 `options[indexOf(answer)]`、各科 answerIndex）；加洗牌时必须把 answer 随洗牌重新映射，不可保留旧索引。

## 2. 题库正确答案位置分布（只统计单选，脚本 /tmp/audit6/stat.py，结果 /tmp/audit6/stat.json）

| 题库 | 题数 | 位置 0/1/2/3 占比 | 运行时 |
|---|---|---|---|
| 语文 after-class-items | 157 | 100/0/0 | 未打乱，必修 |
| 语文 textbook-point-items | 45 | 89/9/2 | 未打乱 |
| 语文 garden-unit1~8 | 111 | 78/12/10（unit2/3/5/6/8 为 79–92%） | 未打乱 |
| 语文 unitN（句中选词/阅读） | 1143 | 43/32/25 | 未打乱，偏置较轻 |
| 英语 unitN_choose | 176 | 76/19/5（unit3 90%，unit4 86%，unit6 79%） | 未打乱 |
| 英语 unitN_listen_choose | 71 | 97/3 | 未打乱 |
| 英语 complete_dialogue / judge_passage | 69 | 100/0 | 未打乱 |
| 英语 learn（unit1-6、appendix 76%、reading_time 100%） | 115 | 71/10/11/5/2 | 未打乱 |
| 数学 unit01-07 items/apply | 921 | 39/31/30（unit01-items 20/20 全在 0） | **已打乱，无影响** |
| 数学 learn/unit01-07 | 40 | 92/8/0（unit03-07 全 0） | 未打乱 |
| 物理 learn ch01-06 | 28 | 100/0 | 未打乱 |
| 物理 review ch01-06 | 276 | 66/22/9/3（ch04 92%，ch03 79%，ch01 70%） | 未打乱 |
| 物理 boss ch01-06 | 75 | 25/56/17/1（ch02 83%在第2项，ch04 64%在第2项） | 未打乱 |
| 物理 其他 data（应用等） | 216 | 40/38/19/3；ch01_application 63%，ch05-lens-application 75% | 未打乱 |
| 化学 lesson_questions | 479 | 47/29/24 | 未打乱 |
| 化学 unit1-7_questions | 173 | 67/25/8（unit3/6/7 为 100%，unit2 84%，unit1 69% 在第2项） | 未打乱 |
| 化学 learn / experiments | 30 / 28 | 93/7；82/14/4 | 未打乱 |

>50% 的偏置文件清单见 stat.py 输出（共约 40 个文件）；上表只列汇总。

## 3. 分科结论

| 科目 | 运行时 | 题库位置偏置 | 不看题能选对的风险 | 需修位置 |
|---|---|---|---|---|
| 语文 | 题目类选择题全部未打乱（部首/听写/配对除外） | 课后题 100%、教材点 89%、园地 78%；其余 43% | 高：课后题总点第 1 项即全对（约 91% 的 CH-112 数字成立） | textbook_point_adapter.dart:59-82（一处覆盖课后/教材点/园地三类，见 entry.dart:1059,1113,1155）；另 sentence_fill_adapter.dart:27-38（unitN 句中选词）、ui/learn_page.dart:173、ui/reading_page.dart:153 |
| 英语 | 仅看图认词打乱 | choose 76%，听选 97%，补全/判断 100%，学页 71% | 高：听选/补全/判断选第 1 项几乎全对；3 选项题基线 33%，实际可达 76–100% | choose_question.dart、dialogue_question.dart、passage_question.dart、listen_choose_question.dart、acceptance_bank.dart（解析处统一洗牌）；learn_script.dart:89、pep_appendix.dart:70、pep_extras.dart:80,104 |
| 数学 | 单元题已打乱（按题干种子） | 单元题 39/31/30 且已打乱；学页 92% | 单元题低；学页检查 40 题 37 题在第 1 项，中 | learn/learn_data.dart:62-66（解析处洗牌并重映射 answer） |
| 物理 | 全部未打乱 | 学页 100%，复习 66%，boss 56% 偏第 2 项，应用类 63–75% | 高：学页、复习；boss 偏 B 也可被利用 | learn/learn_page.dart:224、review/review_page.dart:163,286、ch01–06_boss_page.dart、choice_level_page.dart:226、templates/template_checks.dart:283、exam_logic.dart:115 |
| 化学 | 全部未打乱（recipe 轮换） | unit3/6/7 题库 100%，lesson_questions 47%，学页 93% | 高 | slices/quiz_page.dart:258、review_page.dart:72、learn_page.dart:237、prediction_page.dart:67、phenomenon_page.dart:88 |

## 4. 建议补行（只限选项排布，不改题意；每行均要求：按题 id（或题干）固定种子洗牌，answer 随之重映射，加测试：①同题顺序稳定 ②答案仍可判定 ③全集答案位置各 ≥ 约 1/n−10%）

最佳做法是 packages/shared 提供一个 `shuffleChoiceOptions(id, options, answerIndex)`（共通对话经 #4255 提需求，参考数学 judge.dart:48-52），各科调用；共通排期前各科可先本地实现，再收口。

| 建议行 | 科目 | WBS 行文字 |
|---|---|---|
| CH-112（核实：必修） | 语文 | 保持现文：textbook_point_adapter.dart buildTextbookPointChoiceConfig 按题 id 固定种子洗牌，一处覆盖课后题 157、教材点 45、园地 111 题；补充：sentence_fill_adapter.dart:27-38（unitN 句中选词 43/32/25）与 ui/learn_page.dart:173、ui/reading_page.dart:153 同步按题 id 洗牌；加测试保证 answer 仍可判定且各位置占比不超 50% |
| CH-112-b（建议新增） | 语文 | learn_page / reading_page 题与 unitN 句中选词洗牌（如不并入 CH-112） |
| EN-选项排布（建议新增） | 英语 | choose/dialogue/passage/listen_choose/acceptance 五类解析（domain/*_question.dart、data/acceptance_bank.dart）加载时按题 id 种子洗牌并重算 answerIndex；learn_script.dart:89、pep_appendix.dart:70、pep_extras.dart:80,104 同改；测试：听选、补全对话、判断阅读答案位置各 ≥15% |
| MA-学页选项排布（建议新增） | 数学 | learn/learn_data.dart:62-66 解析 LearnCheck 时按 stem 种子洗牌并重映射 answer（学页 40 题 92% 在第 1 项；单元题已由 displayOptions 打散，不动） |
| PH-选项排布（建议新增） | 物理 | learn_page、review_page、六章 boss_page、choice_level_page、template_checks（283-296）、exam_logic（115）：在题目解析处按题 id 洗牌并重映射 answerIndex；boss 偏第 2 项（56%）与 review 偏第 1 项（66%）一并打散；测试：各章答案位置占比 ≤50% |
| CHEM-选项排布（建议新增） | 化学 | quiz_page、review_page、learn_page、prediction_page、phenomenon_page：解析 Question 时按题 id 洗牌并重映射 answerIndex（unit3/6/7 题库 100% 在第 1 项）；recipe_page.dart:44 的轮换改为按步骤 id 种子洗牌 |
| SH-共用工具（可选） | 共通 | 经 #4255 提需求：packages/shared 增加 shuffleChoiceOptions，供五科调用，附位置分布断言测试辅助 |

另注：只改代码洗牌即可消除运行时风险，题库 JSON 的位置分布无需改（也可顺带改题库，但会与题意审核耦合，不建议）。排布修复后，建议在各科 CI 加「答案位置占比 ≤50%」的断言。

## 5. 局限
- 未运行 App；「已打乱」以代码为准。数学 displayOptions 是确定性种子洗牌，测试仅断言 unit01 的 20 题；unit02-07 位置分布未实测（Dart Random 无法在此复算）。
- 题库统计只数含 options/choices 的对象，多选（语文接龙 26 题）、排序类（化学 10、物理 4、英语 dialogue_play 13）归为 multi/unk 未计入。物理若干文件（ch0X_boss 等）在代码中经单独 logic 类解析，渲染处已逐一核对为按序。
