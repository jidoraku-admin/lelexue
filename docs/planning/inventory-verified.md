# 游戏功能盘点核对结果（逐条核对）

- 核对人：项目总监核对支线（Claude，共通/全项目，#68）
- 核对日期：2026-12-03（第二次复核）；基线：origin/main @ 921da71（第一次核对基于 4a0636e，结果已由 PR #449 合并入 main）
- 第二次复核的变化见文末「第二次复核变化记录」
- 被核对文件：docs/architecture/game-feature-inventory.md（2026-12-02，未改动原文）
- 状态：待总监审核（本文件是核对记录，不是验收结论；验收仍按 stage:acceptance 执行）

## 范围与口径

- 范围：盘点表中标记为「有」「在审」「未核实」的功能，共 35 条（英语 7、数学 3、语文 5、物理 9、化学 8、共通 3）。「部分」「未做」条目不在本次范围内；框架玩法（标「部分」）本次未核对。
- 完成度：**完成** / **部分完成** / **未完成** / **无法判定**。
- 「完成」的口径：代码中存在页面、已接入路由（entry / main）、有实际判题或数据逻辑。不等于产品验收，也不等于内容质量验收。
- 依据格式：文件路径与行号；PR 号。PR 状态用 GitHub API 查询（2026-12-03）。

## 汇总

| 结论 | 条数 |
|---|---|
| 完成 | 25 |
| 部分完成 | 7 |
| 未完成 | 3 |
| 无法判定 | 0 |

盘点表「在审」对应的 9 个 PR 实际状态：5 个已合并（#254、#265、#284、#292、#301），1 个已撤回（#297），2 个仍开放（#296、#298；GitHub 当前显示与 main 无冲突，但仍与 0024 冲突），1 个为空 PR（#290，净改动 0）。盘点的状态需要更新。（第一次核对写的「6 条已合并」有误，应为 5 条。）

另有一项盘点写「有」但实际是页面外壳：英语「补救练习」不判对错，作答完毕即解除验收锁定（见问题 9）。

## 需要关注的问题（优先级排序）

1. **物理第一章应用关不存在。** 盘点「未核实」可以确定：main 上没有。`assets/data/levels.json` 只登记了第二章概念关；`SliceLevel` 只有 p1–p4（`apps/physics/lib/core/slice_progress.dart:7` 一带）；`entry.dart` 中第一章入口只有 P1–P4 闯关（`_pageFor`）与章 Boss（`apps/physics/lib/entry.dart:120`）。docs/product/physics.md 第 2.1 节要求每章「概念关 → 观测关 → 应用关」，第 2.2 节定义应用关为情境小任务。第一章的观测关、应用关、复习关在 main 上均未实现。另：physics.md 第 6.2 节把「速度挑战、数据判读」列为第一章玩法，代码中未找到，需要物理学科说明是否取消。

2. **#290（第二章应用关）的 PR 净改动为 0。** PR head 上的提交 `b283621a` 是「撤回第二章应用关题目常量，依据 0024 暂缓」，GitHub 显示 `changed_files=0`。PR 仍为 open，盘点写「在审」不准确。按 0024 第 5 点，物理第二章起的新切片暂缓开发，此 PR 不应合并。

3. **#296、#298（第三、五章概念关）与 0024 冲突，且与 main 有冲突。** 两个 PR 都新增按章写的 Dart 题目文件（`ch03_temperature_questions.dart`、`ch05_lens_concept_questions.dart`），违反 0024 第 1 点「题目一律数据化」。第二次复核时两个 PR 的 `mergeable_state` 均为 `clean`（第一次核对时为 `dirty`），即与 main 已无文件冲突，但 0024 冲突仍在。#297（第四章概念关）已于 2026-12-02 被总监关闭、未合并（依据 0024），盘点仍写「在审」，需要改为「已撤回」。

4. **化学第一、二单元 2★/3★ 内容仍是 Dart 常量。** `apps/chemistry/lib/content/` 下有 `chemistry_unit1_level2_content.dart`、`chemistry_unit1_level3_content.dart`、`chemistry_unit2_level2_content.dart`、`chemistry_unit2_level3_content.dart` 等文件。0024 第 3 点要求补建数据加载层并把题目改为结构化文件，目前未完成。盘点已注明「0009 违规，见 0024」，本次核对确认该问题仍然存在。

5. **英语「间隔复习」只有领域逻辑，没有接入界面。** `apps/english/lib/domain/spaced_review.dart`（第 1、3、7、15 天间隔，`ReviewSchedule`、`planDailyReview`）只被 `apps/english/test/spaced_review_test.dart` 引用，`apps/english/lib` 其他位置没有调用。学生无法看到每日复习任务。错题本的「复习关」（`level_page.dart:88`）是另一套机制。盘点写「有（已合并）」不准确。

6. **化学 3★ 间隔复习在线上不启用。** 入口代码已接好（`apps/chemistry/lib/entry.dart:205`），但 `apps/chemistry/lib/config.dart:3` 中 `chemistryReviewInterval = null`。`review_schedule.dart` 规定间隔未配置时 3★ 不启用。盘点写「有」会让人以为功能已上线。

7. **【已解决】化学 E1–E4 题库各 6 题。** 第一次核对时 E1、E3 只有 3 题、E2 为 4 题；第二次复核（main @ 921da71）中 `apps/chemistry/lib/content/chemistry_content.dart` 的 `e1-q1`–`e1-q6`、`e2-q1`–`e2-q6`、`e3-q1`–`e3-q6`、`e4-q1`–`e4-q6` 均已存在，满足 `apps/chemistry/lib/scoring/chemistry_scoring.dart`（`minAttempts = 5`，正确率 ≥80%）的题量下限。

8. **英语 Unit 2、3 只完成了合并，内容未核对。** #254、#265 已合并，但 `apps/english/assets/data/index.json` 中 Unit 1 的 `validation` 为 `failed`（见 #44），Unit 2、3 为 `not_checked`。`knowledge_points.dart:3` 写明「核对完成前不得发布」。Unit 1 在界面上标注「词表待核对（仅内部试玩）」（`unit_list_page.dart:90`）。

9. **英语补救练习是页面外壳，不判对错。** `apps/english/lib/ui/remediation_page.dart` 只记录作答（L120），不与正确答案比较；全部作答后即 `pop(true)`（L80），解除单元验收的锁定。学生可以不答对、只要答完就能再次挑战验收，这会削弱「90% 门槛」的意义。需要英语学科与总监确认补救的通过规则（建议：补救题需答对，或至少说明为什么不需要）。

10. **物理第二章概念关没有通关判定。** 第二章概念关使用的是数据驱动的 `ChoiceLevelPage`（`choice_level_page.dart:88–92` 只显示「答对数」），不进入 `SliceProgress`，也不计算 physics.md 规定的 1★ 结算。

## 逐条核对结果

### 英语（7 条）

| # | 功能（盘点状态） | 核对结论 | 依据 |
|---|---|---|---|
| E1 | 练习引擎与题型（有） | 完成 | 下落：`ui/falling_game_page.dart:77、126` 调用 `FallingRound.hit`；配对：`match_game_page.dart:55` 调用 `MatchGame.flip`；猜测：`guess_game_page.dart:48、57` 调用 `TwentyQuestions.ask/guess`；UNO：`word_uno_page.dart:57、69、78` 调用 `play/draw` |
| E2 | 单元地图与关卡（有） | 完成 | `ui/unit_map_page.dart:107–109、289–290`；`domain/progress.dart:240–247` 按前一关通过解锁；`unit_list_page.dart` 与 `data/unit_index.dart` 读取单元数据 |
| E3 | 单元验收与 90% 门槛（有） | 完成 | 门槛：`domain/unit_acceptance.dart:7、52`（`correct*10 >= total*9`）；通过后写入：`ui/acceptance_page.dart:122`；验收入口条件：`unit_map_page.dart:122`（2★ 知识点数量） |
| E4 | 补救练习（有） | **部分完成（页面外壳，不判对错）** | 失败进入补救：`acceptance_page.dart`（`startAcceptanceRemediation`）。补救页 `ui/remediation_page.dart:120` 只记录选项 `_answers[q.id] = i`，没有与正确答案比较；`_complete`（约 L55–69）调用 `finishAcceptanceRemediation` 并标记完成；返回 `pop(true)`（L80）后解除验收锁定。即学生不论答对与否，作答完毕即可再次验收。另见 `ui/level_page.dart:84–86` 的补救关通过清除逻辑，对应的是关卡练习而非验收补救 |
| E5 | 间隔复习（有，已合并） | **部分完成** | 调度逻辑存在（`domain/spaced_review.dart:1–16`，`ReviewSchedule` 与 `planDailyReview`），但 `apps/english/lib` 中无任何调用，只有 `test/spaced_review_test.dart` 引用。无页面，学生不可见 |
| E6 | 解锁下一单元首关（在审，#254） | 完成（盘点状态过期） | PR #254 已合并。`domain/progress.dart:237` `markAcceptancePassed`；`ui/unit_list_page.dart:36–39` 下一单元首关按前一单元 `acceptancePassed` 锁定；`acceptance_page.dart:122` 通过时写入 |
| E7 | Unit 2、3 知识点清单与验收入口（在审，#265，#190 继续） | **部分完成** | #265 已合并。Unit 2、3 数据文件存在（`assets/data/unit2.json`、`unit3.json`，各 7 个知识点），但 `index.json` 中为 `not_checked`，`knowledge_points.dart:3` 写明未核对前不得发布。内容未核对，不能进入推广 |

### 数学（3 条）

| # | 功能（盘点状态） | 核对结论 | 依据 |
|---|---|---|---|
| M1 | 第一单元游戏 unit01（有） | 完成 | 判题：`apps/math/lib/unit01/judge.dart:29–33`（选项必须在题目选项中且等于答案）；页面调用：`unit01_page.dart:34–35` 并记录掌握度；题目从 `assets/data/math-g3-unit01-items.json` 读取 |
| M2 | 等级解锁与第 2 岛入口（在审，#284） | 完成（盘点状态过期） | PR #284 已合并。解锁表：`unlock/island_unlock.dart:25–41`（第 2 岛需 2 级）；入口页：`unlock/island_entry_page.dart` 只显示锁定/开放提示，不进入关卡；等级来自经验：`xp/xp_ledger.dart:30`（每 50 经验升一级）；接入：`entry.dart:115–125` |
| M3 | 向导（有） | **部分完成** | `unit01_page.dart:75` 只有一句开场台词（视视），以及 `unit01_page.dart:41` 的错题提示。没有多步骤向导流程。盘点标「有」可以接受，但需注明是最小版 |

另：第 2 岛内容未做，与盘点一致（`island_entry_page.dart` 注释写明「只开放入口与向导介绍，不做关卡」）。

### 语文（5 条）

| # | 功能（盘点状态） | 核对结论 | 依据 |
|---|---|---|---|
| C1 | 字与拼音配对（有） | 完成 | `domain/match_session.dart:47–79`（`MatchOutcome.correct/wrong`）；页面：`ui/match_page.dart:41` |
| C2 | 偏旁选字（有） | 完成 | `domain/radical_pick_session.dart:78–99`；页面：`ui/radical_pick_page.dart:37`。题干偏旁来自 `chinese-unit1.json` 的 `stepB_cardplay`（`radical_pick_adapter.dart:3`） |
| C3 | 句中选词填空（有） | 完成 | `domain/sentence_fill_session.dart:85–106`（`chosen.id == q.answer.id`，错误不前进）；页面：`ui/sentence_fill_page.dart:41` |
| C4 | 阅读选择题（有） | 完成 | `domain/reading_session.dart:84–91`；页面：`ui/reading_page.dart:39–49` |
| C5 | 举一反三选词迁移（在审，#292） | 完成（盘点状态过期） | PR #292 已合并。`entry.dart:135–144`（`step-transfer`）；数据：`chinese-unit1.json` 的 `stepTransfer.questions`；复用句中选词会话：`sentence_fill_adapter.dart:24` |

另：词语接龙（出牌）未做，与盘点一致。`stepB_cardplay` 数据只用于偏旁选字的题干，没有出牌玩法。

### 物理（9 条）

| # | 功能（盘点状态） | 核对结论 | 依据 |
|---|---|---|---|
| P1 | 第一章 P1 刻度尺读数（首关，有） | 完成 | 题目 5 题：`first_slice_questions.dart`；判题：`first_slice_questions.dart:34–38` 调用 `isCorrectRulerLength`；容差 0.02 cm：`core/readings.dart:7–19`；页面判题与结算：`main.dart`（`FirstSlicePage._submit`，`_buildSummary` 中以 `meetsLevel1Rule` 决定 `pop(ok)`，`main.dart:196`） |
| P2 | 第一章 P2–P4（速度、匀速变速、参照物，有） | 完成 | P2 判题：`core/speed_answer.dart:66–85`（数值与单位，容差按 `speedRelativeTolerance`），页面 `p2_speed_page.dart:34` 与 `:119`；P3 判题：`p3_uniform_questions.dart:28`；P4 判题：`p4_frame_questions.dart:17`。三页均 `passesSliceLevel`（≥5 题且 ≥80%，`core/slice_progress.dart:10`）后 `pop(passed)`，入口与解锁：`entry.dart:82–84`（`_open`）、`:106` |
| P3 | 第一章章 Boss 与补救（有） | 完成 | 判定：`ch01_boss_logic.dart:55–98`（`answer`、`passed`、`weakPoints`、`remediationFor` 补救题）；页面阶段：`ch01_boss_page.dart:24`（挑战 → 失败 → 补救 → 通过）；题库 12 题，`ch01_boss_questions.dart` 中均有 `correctIndex` |
| P4 | 第一章徽章预览、闯关顺序（有，#288） | 完成（仅本地预览） | 闯关顺序：`core/slice_progress.dart:19–22`（P1 → P2 → P3 → P4）；徽章：`core/slice_progress.dart:27`；入口页 `entry.dart` 显示「已获得…（本地预览，尚未上报）」。与 #288 描述一致，徽章不发布掌握度事件 |
| P5 | 灯灯引导（有，#271） | 完成 | `main.dart:37`（`_introDismissed`）、`main.dart:95`（「知道了」收起）。#271 已合并 |
| P6 | 第二章概念关（有） | **部分完成** | 数据驱动：`assets/data/ch02-sound-concept.json`（5 题，`answer` 为下标）；解析与校验：`data/choice_level.dart:110–125`；页面：`choice_level_page.dart:24–35`（判题有效）。但页面只显示「答对数」（`choice_level_page.dart:88–92`），不计入闯关进度，也没有 physics.md 规定的 1★ 结算。入口：`levels.json` 中登记 |
| P7 | 第一章应用关（未核实） | **未完成** | 代码中不存在。`levels.json` 只有 `ch02-sound-concept`；`SliceLevel` 只有 p1–p4；未找到应用类页面或题目。physics.md 第 2.1、2.2 节要求第一章有应用关 |
| P8 | 第二章应用关（在审，#290） | **未完成** | PR #290 的 head 提交 `b283621a` 是「撤回第二章应用关题目常量，依据 0024 暂缓」，GitHub 显示 `changed_files=0`。main 上没有应用关。0024 第 5 点：物理第二章起的新切片暂缓开发 |
| P9 | 第三至五章概念关（在审，#296、#297、#298） | **未完成** | main 上没有（`entry.dart` 无第三至五章入口）。#297 已于 2026-12-02 被总监关闭、未合并（依据 0024，评论见该 PR）。#296、#298 仍 open（第二次复核时 `mergeable_state=clean`），且按章写 Dart 题目（`ch03_temperature_questions.dart`、`ch05_lens_concept_questions.dart`），与 0024 第 1 点冲突 |

另：第一章观测关、复习关、动画故事未做，与盘点一致。

### 化学（8 条）

| # | 功能（盘点状态） | 核对结论 | 依据 |
|---|---|---|---|
| H1 | 第一单元下落选择（有） | 完成 | 判题：`slices/u1_drop_select/u1_drop_select_page.dart:40` 调用 `q.isCorrect(option)`；入口：`entry.dart:186` |
| H2 | 第一单元仪器配对（在审，#301） | 完成（盘点状态过期） | PR #301 已合并。判题：`slices/u1_match/u1_match_page.dart:56`；入口：`entry.dart:198`（`U1MatchLoader`） |
| H3 | 第一、二单元 2★/3★ 内容（有） | **部分完成** | 内容文件存在但是 Dart 常量：`content/chemistry_unit1_level2_content.dart`、`chemistry_unit1_level3_content.dart`、`chemistry_unit2_level2_content.dart`、`chemistry_unit2_level3_content.dart`。0024 第 1、3 点要求数据化，尚未完成 |
| H4 | E1 收集方法选择（有） | 完成 | `slices/e1_collect_method/e1_page.dart` 使用 `QuizPage`；判题：`slices/quiz_page.dart:48`、`content/question.dart:30`。题库 6 题（`chemistry_content.dart` 中 `e1-q1`–`e1-q6`），满足 1★ 的 5 题下限（第二次复核更正，见问题 7） |
| H5 | E2 过氧化氢制氧（有） | 完成 | `e2_h2o2_oxygen/e2_page.dart` 使用 `QuizPage`，题库 6 题（`e2-q1`–`e2-q6`，第二次复核更正）。拖拽搭建未实现，页面注释已说明（第一版为学科内选择题） |
| H6 | E3 带火星木条检验（有） | 完成 | `e3_oxygen_test/e3_page.dart` 使用 `QuizPage`；题库 6 题（`e3-q1`–`e3-q6`，第二次复核更正） |
| H7 | E4 木炭、铁丝燃烧（有，#262 在途） | 完成（盘点状态过期） | PR #262 已合并。`e4_charcoal_iron/e4_page.dart` 使用 `QuizPage`，题库 6 题，含安全提示 |
| H8 | 学习进度页、向导台词、3★ 复习（有，#282、#280、#291） | **部分完成** | 进度页：`entry.dart:70`（`ProgressPage`，#282）；向导台词：`entry.dart:239、263`（`chemistry_guide.dart`，#280）；3★ 复习入口在 `entry.dart:205` 已接，但 `config.dart:3` 中 `chemistryReviewInterval = null`，`review_schedule.dart:7–18` 规定未配置时 3★ 不启用，线上实际不可见 |

另：「故事与人物」「第二单元其余切片」未做，与盘点一致。

### 共通（3 条）

| # | 功能（盘点状态） | 核对结论 | 依据 |
|---|---|---|---|
| S1 | 家长登录设计（有，#253，0019） | 完成（仅设计文档） | PR #253 已合并，文件 `docs/architecture/shared/identity.md`。这是设计，不包含实现，盘点「未做」的「家长与学生登录开发」仍成立 |
| S2 | 学生登录草案、短信桩（有，未启用，#229、#240） | 完成（未启用） | #229 已合并（identity §8 草案）；#240 已合并：`services/identity/src/main/java/jidoraku/lelexue/identity/SmsSender.java`、`LocalLogSmsSender.java`，测试 `LocalLogSmsSenderTest.java`。与「未启用」描述一致 |
| S3 | hub 登记（有，#211、#239） | 完成 | `apps/hub/lib/registry.dart:36–58` 登记五个学科入口。#211 已关闭未合并，由 #239 替代（已合并） |

## 对盘点表的建议修改（待总监决定，不改原文）

1. 「在审」改为实际状态：#254、#265、#284、#292、#301 为已合并（盘点「在审」的 PR）；#297 为已撤回；#290 为空 PR（净改动 0）；#296、#298 为开放，与 0024 冲突。另有盘点「有」的依据 PR #262、#271、#288、#282、#280、#291、#229、#240、#239 均已合并。
2. 物理「第一章应用关」从「未核实」改为「未完成（代码中不存在）」。
3. 英语「间隔复习」改为「部分完成（无界面接入）」；英语「补救练习」改为「部分完成（不判对错）」。
4. 化学「3★ 复习」改为「部分完成（配置为空，未启用）」；化学「第一、二单元 2★/3★ 内容」改为「部分完成（Dart 常量，违反 0024）」。
5. 英语「Unit 2、3 清单」改为「已合并，内容未核对」。
6. 数学「向导」「物理第二章概念关」注明为最小版/无通关判定。

## 需要总监或学科确认的事项

- 物理 physics.md 第 6.2 节列出的第一章「速度挑战、数据判读」在代码中未找到：请物理学科说明是否取消。
- 物理 #296、#298 是否继续：按 0024 应撤回，或改为数据文件提交（总监裁定）。
- 英语补救练习的通过规则：是否要求答对（见问题 9）。
- 英语 Unit 1 为 `failed`，仅内部试玩；Unit 2、3 未核对，上线前需核对（由英语学科 #190 继续）。

## 第二次复核变化记录（2026-12-03，基线 origin/main @ 921da71）

- 复核范围：第一次核对的 35 条全部重新检查结论。main 自 4a0636e 起改动的应用代码（`apps/chemistry`、`apps/chinese`、`apps/math/lib/unlock/island_unlock.dart`）已重读；其余条目依据的文件未变，抽查约 15 处行号仍有效（如 `apps/physics/lib/entry.dart:120`、`apps/english/lib/domain/progress.dart:237`、`apps/english/lib/ui/remediation_page.dart:80、120`）。
- 结论计数不变：完成 25、部分完成 7、未完成 3、无法判定 0。
- 更正：化学 E1–E4 题库各 6 题（问题 7、H4、H5、H6 已改）。
- 更正：盘点「在审」的 PR 中 5 个已合并，不是 6 个（汇总段已改）。
- 更新：#296、#298 当前 `mergeable_state=clean`（与 main 无文件冲突），与 0024 的冲突仍在。
- 重新确认：物理第一章应用关在 main 上不存在（`levels.json` 只有 `ch02-sound-concept`，`SliceLevel` 只有 p1–p4）。英语间隔复习仍只被测试引用，无界面调用。
- 盘点范围外的观察（不改盘点状态，请学科确认）：
  - 英语 `apps/english/lib/data/analytics_recorder.dart` 已有 `AnalyticsRecorder` 与本地队列，并被 `unit_list_page.dart`、`remediation_page.dart`、`level_page.dart`、`acceptance_page.dart` 引用；盘点写「埋点：未做（#269 待认领）」，两者不一致。
  - 远端存在多个核对分支：`docs/inventory-verified`（含 18 次「复核」提交，与 main 无祖先关系）、`docs/inventory-verified-2026-12-03`、`docs/inventory-verified-20261203`、`docs/inventory-verified-cross-check`。本次因无法快进合并到 `docs/inventory-verified`，未覆盖其历史，改用新分支提交。建议总监决定清理。
