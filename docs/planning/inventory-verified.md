# 游戏功能盘点核对结果（逐条核对，第二次复核）

- 核对人：项目总监核对支线（Claude，全项目，#68）
- 核对日期：2026-12-03；基线：origin/main @ 18a93fc（上一轮基线为 4a0636e，见「与上一轮的差异」）
- 被核对文件：docs/architecture/game-feature-inventory.md（2026-12-02，未改动原文）
- 状态：待总监审核（本文件是核对记录，不是验收结论；验收仍按 stage:acceptance 执行）
- 上一轮结果已合并为 PR #449，本次在同一文件上更新，不另起文件。

## 范围与口径

- 范围：盘点表中标记为「有」「在审」「未核实」的功能，共 35 条（英语 7、数学 3、语文 5、物理 9、化学 8、共通 3）。「部分」「未做」条目不在本次范围内；框架玩法（标「部分」）本次未核对。
- 完成度：**完成** / **部分完成** / **未完成** / **无法判定**。
- 「完成」的口径：代码中存在页面、已接入路由（entry / main）、有实际判题或数据逻辑。不等于产品验收，也不等于内容质量验收。
- 依据格式：文件路径与行号；PR 号。PR 状态用 GitHub REST API 查询（2026-12-03）。
- 核对深度：英语、物理、化学的条目本次逐一重读了代码与接入点。数学与语文的条目本次只抽查了文件存在、判题会话与入口接入，行号沿用上一轮（4a0636e）的结论，已在表中注明。

## 汇总

| 结论 | 条数 |
|---|---|
| 完成 | 25 |
| 部分完成 | 8 |
| 未完成 | 2 |
| 无法判定 | 0 |

PR 状态（盘点「在审」的 9 条）：#254、#265、#284、#292、#301、#262、#271、#288、#282、#280、#291 已合并；#290 已合并但净改动为 0（changed_files=0）；#296、#298、#303、#286 在 2026-12-03 合并（上一轮记为开放，已过时）；#297 已关闭未合并。

## 与上一轮（4a0636e 基线）的差异

上一轮结论中以下内容已过时，本次已更新：

1. **物理 #296、#298 已合并**（2026-12-03 14:01、14:06）。上一轮记为「开放、dirty、与 0024 冲突」，现在两项都已在 main 上（`entry.dart:164`、`:171`）。两者都是按章写的 Dart 题目，与 0024 第 1 点、第 5 点冲突，见问题 2。
2. **物理 #286（第二章观测关）、#303（第六章概念关）已合并**，上一轮不在盘点之内。#303 的题目为数据文件 `ch06-mass-density.json`，经 `levels.json` 登记，符合 0024；#286 是玩法机制，按 0024 第 4 点可以写代码，但仍属第二章起的切片，见问题 2。
3. **化学 E1、E3 题库已扩充到 6 题**（`chemistry_content.dart` 中 `e1-q1`–`e1-q6`、`e3-q1`–`e3-q6`），满足 1★ 的「不少于 5 题」。上一轮的问题 7 已解决，本次撤回。
4. **英语间隔复习已接入页面调用**（`unit_map_page.dart:78–80`），但传入的排程是空列表，并且代码注释写明「排程尚未持久化（WBS 11.x），目前没有到期的据点」。学生仍然看不到复习任务。
5. **物理 #290 合并时净改动为 0**。盘点写「在审」已过时，应改为「已合并，无内容」。

## 需要关注的问题（优先级排序）

1. **物理第一章应用关不存在（确认）。** `assets/data/levels.json` 只登记了 `ch02-sound-concept` 与 `ch06-mass-density`；`SliceLevel` 只有 `p1`–`p4`（`apps/physics/lib/core/slice_progress.dart:7`）；`entry.dart` 中第一章入口只有 P1–P4 闯关（`_titles`，约 L43–45）与章 Boss（`entry.dart:123`）。docs/product/physics.md 第 2.1 节要求每章「概念关 → 观测关 → 应用关」，第 2.2 节定义应用关为情境小任务。第一章观测关、应用关、复习关在 main 上均未实现。另：physics.md 第 6.2 节列出的第一章「速度挑战、数据判读」在代码中未找到，需要物理学科说明是否取消。

2. **物理第三、五章概念关已合并，与 0024 冲突（需总监裁定）。** 0024（2026-12-02）第 1 点要求题目一律数据化，第 5 点规定「数据化完成前，物理第二章起的新切片暂缓开发」。合并的内容为：
   - 第三章：`apps/physics/lib/ch03_temperature_questions.dart`（`judge` 在 L18），入口 `entry.dart:164`；
   - 第五章：`apps/physics/lib/ch05_lens_concept_questions.dart`（`judge` 在 L19），入口 `entry.dart:171`；
   - 第二章观测关 `ch02_pitch_observation_page.dart`（#286，`entry.dart:156`），是机制代码，0024 第 4 点允许，但仍属第二章起的切片，需裁定是否追认；
   - 第四章概念关 #297 已关闭未合并，第四章在 main 上没有入口。
   这些合并均晚于 0024 发布。需要总监裁定：追认、改为数据文件，还是回退。

3. **物理 #290（第二章应用关）已合并但没有内容（净改动 0）。** main 上没有第二章应用关。盘点应改为「未完成（PR 为空）」。

4. **英语「补救练习」是页面外壳，不判对错（本次确认）。** `apps/english/lib/ui/remediation_page.dart:120` 只记录选项 `_answers[q.id] = i`，全文件没有任何地方把选择与正确答案比较（`_answers` 只在 L94 读取用于显示已选项）。`_complete`（L46）调用 `finishAcceptanceRemediation` 后，`remediation-next`（L126、L131）即进入完成状态；返回 `pop(true)` 后解除单元验收锁定。学生答完即可再次验收，「90% 门槛」的意义被削弱。需要英语学科与总监确认补救的通过规则。

5. **英语间隔复习无到期据点，学生不可见（本次更新）。** `apps/english/lib/domain/spaced_review.dart` 的调度逻辑存在，`unit_map_page.dart:78–80` 调用 `planDailyReview(schedules: const <ReviewSchedule>[])`，结果恒为空。盘点写「有（已合并）」不准确，应改为「部分完成（逻辑存在，输入为空，无界面）」。

6. **化学第一、二单元 2★/3★ 内容仍是 Dart 常量，并有新增文件需核对。** 0024 第 1 点「暂停新增」、第 3 点「补建数据加载层并改为结构化文件」。main 上仍有 `chemistry_unit1_level2_content.dart`（122 行）、`chemistry_unit1_level3_content.dart`、`chemistry_unit2_level2_content.dart`、`chemistry_unit2_level3_content.dart`（236 行）。另外 #301（仪器配对，2026-12-03 合并）新增了 `chemistry_unit1_match_content.dart`（116 行 Dart 常量），是否属于「暂停新增」范围，需总监裁定。

7. **化学 3★ 间隔复习线上不启用（确认）。** `apps/chemistry/lib/config.dart:3` 中 `chemistryReviewInterval = null`；`entry.dart:53` 传入、`entry.dart:205` 接入入口；`review_schedule.dart` 规定间隔未配置时 3★ 不启用。盘点写「有」容易让人以为功能已上线，应注明「配置为空，未启用」。

8. **英语 Unit 1 为 failed，Unit 2、3 为 not_checked（确认）。** `apps/english/assets/data/index.json` 中 Unit 1 `validation` 为 `failed: 见 #44 待核对`，Unit 2、3 为 `not_checked`。`unit_list_page.dart:90` 对 Unit 1 显示「词表待核对（仅内部试玩）」。`knowledge_points.dart:3` 写明核对完成前不得发布。

9. **物理第二章概念关没有通关判定（确认）。** 第二章概念关使用的是数据驱动的 `ChoiceLevelPage`，结束页只显示 `本关结束：答对 $correct / ${_results.length}`（`choice_level_page.dart` 结束页）。它不进入 `SliceProgress`，也没有 physics.md 规定的 1★ 结算。

## 逐条核对结果

### 英语（7 条）

| # | 功能（盘点状态） | 核对结论 | 依据 |
|---|---|---|---|
| E1 | 练习引擎与题型（有） | 完成 | 下落：`ui/falling_game_page.dart:77、126` 调用 `FallingRound.hit`；配对：`match_game_page.dart:55`；猜测：`guess_game_page.dart:48、57`；UNO：`word_uno_page.dart:57、69、78` |
| E2 | 单元地图与关卡（有） | 完成 | `ui/unit_map_page.dart`；`domain/progress.dart:240–247` 按前一关通过解锁；`unit_list_page.dart` 读取单元数据 |
| E3 | 单元验收与 90% 门槛（有） | 完成 | 门槛：`domain/unit_acceptance.dart:7、52`（`correct*10 >= total*9`）；通过写入：`ui/acceptance_page.dart:122` |
| E4 | 补救练习（有） | **部分完成（页面外壳，不判对错）** | `ui/remediation_page.dart:120` 只记录选项，不与答案比较；`_complete`（L46）即完成；返回 `pop(true)` 解除验收锁定。详见问题 4 |
| E5 | 间隔复习（有，已合并） | **部分完成（无界面）** | 调度逻辑：`domain/spaced_review.dart`；调用：`ui/unit_map_page.dart:78–80`，传入空排程；注释写明排程未持久化（WBS 11.x）。详见问题 5 |
| E6 | 解锁下一单元首关（在审，#254） | 完成（PR 已合并） | PR #254 于 2026-12-01 合并。`domain/progress.dart:237` `markAcceptancePassed`；`ui/unit_list_page.dart:38` 下一单元首关按前一单元 `acceptancePassed` 锁定 |
| E7 | Unit 2、3 知识点清单与验收入口（在审，#265，#190 继续） | **部分完成（内容未核对）** | PR #265 于 2026-12-01 合并。`assets/data/unit2.json`、`unit3.json` 存在，`index.json` 中为 `not_checked`。详见问题 8 |

### 数学（3 条）

| # | 功能（盘点状态） | 核对结论 | 依据 |
|---|---|---|---|
| M1 | 第一单元游戏 unit01（有） | 完成 | 判题：`apps/math/lib/unit01/judge.dart:29–33`；页面：`unit01_page.dart:34–35`；题目：`assets/data/math-g3-unit01-items.json`。本次抽查确认文件存在，行号沿用上一轮 |
| M2 | 等级解锁与第 2 岛入口（在审，#284） | 完成（PR 已合并） | PR #284 于 2026-12-02 合并。解锁表：`unlock/island_unlock.dart:25–41`（第 2 岛需 2 级）；经验：`xp/xp_ledger.dart`（每 50 经验升一级）；入口页只显示锁定或开放提示：`unlock/island_entry_page.dart` |
| M3 | 向导（有） | **部分完成（最小版）** | `unit01_page.dart:88` 只有一句开场台词（视视），`unit01_page.dart:41` 为错题提示。没有多步骤向导流程。盘点标「有」可以接受，但需注明为最小版 |

另：第 2 岛内容未做，与盘点一致（`island_entry_page.dart` 注释写明「只开放入口与向导介绍，不做关卡」）。

### 语文（5 条）

| # | 功能（盘点状态） | 核对结论 | 依据 |
|---|---|---|---|
| C1 | 字与拼音配对（有） | 完成 | `domain/match_session.dart`（`MatchOutcome.correct/wrong`）；页面：`ui/match_page.dart` |
| C2 | 偏旁选字（有） | 完成 | `domain/radical_pick_session.dart`；页面：`ui/radical_pick_page.dart`；题干来自 `chinese-unit1.json` 的 `stepB_cardplay` |
| C3 | 句中选词填空（有） | 完成 | `domain/sentence_fill_session.dart`（`chosen.id == q.answer.id`，错误不前进）；页面：`ui/sentence_fill_page.dart` |
| C4 | 阅读选择题（有） | 完成 | `domain/reading_session.dart`（`ReadingSession`）；页面：`ui/reading_page.dart` |
| C5 | 举一反三选词迁移（在审，#292） | 完成（PR 已合并） | PR #292 于 2026-12-02 合并。入口：`entry.dart:138`（`step-transfer`）；复用句中选词会话：`sentence_fill_adapter.dart` |

另：词语接龙（出牌）未做，与盘点一致。

### 物理（9 条）

| # | 功能（盘点状态） | 核对结论 | 依据 |
|---|---|---|---|
| P1 | 第一章 P1 刻度尺读数（首关，有） | 完成 | 题目：`first_slice_questions.dart`；判题：`isCorrectRulerLength`，容差 0.02 cm（`core/readings.dart:7–19`）；结算：`main.dart:180`（`meetsLevel1Rule`），`main.dart:196` 以 `pop(ok)` 返回 |
| P2 | 第一章 P2–P4（速度、匀速变速、参照物，有） | 完成 | P2 判题：`core/speed_answer.dart:66–85`；P3：`p3_uniform_questions.dart`；P4：`p4_frame_questions.dart`。三关均以 `passesSliceLevel`（≥5 题且 ≥80%，`core/slice_progress.dart:10`）通关；入口：`entry.dart:_open` 与 `_titles`（L43–45） |
| P3 | 第一章章 Boss 与补救（有） | 完成 | 判定：`ch01_boss_logic.dart:55–98`；页面阶段：`ch01_boss_page.dart`（挑战 → 失败 → 补救 → 通过）；题库：`ch01_boss_questions.dart`；入口：`entry.dart:123` |
| P4 | 第一章徽章预览、闯关顺序（有，#288） | 完成（仅本地预览） | 闯关顺序：`core/slice_progress.dart:19–22`；徽章：`core/slice_progress.dart:27`；`entry.dart:~119` 显示「已获得…（本地预览，尚未上报）」。与 #288 描述一致 |
| P5 | 灯灯引导（有，#271） | 完成 | `main.dart`（`_introDismissed`，「知道了」收起）。#271 已于 2026-12-01 合并 |
| P6 | 第二章概念关（有） | **部分完成** | 数据驱动：`assets/data/ch02-sound-concept.json`；页面：`choice_level_page.dart`，结束页只显示答对数，不计入闯关进度，没有 1★ 结算。入口：`levels.json` 登记，`entry.dart:~86` 生成。详见问题 9 |
| P7 | 第一章应用关（未核实） | **未完成** | 代码中不存在。详见问题 1 |
| P8 | 第二章应用关（在审，#290） | **未完成（PR 为空）** | PR #290 于 2026-12-03 合并，`changed_files=0`。main 上无应用关页面或题目。0024 第 5 点暂缓。详见问题 3 |
| P9 | 第三至五章概念关（在审，#296、#297、#298） | **部分完成** | #296（第三章）、#298（第五章）于 2026-12-03 合并，题目为 Dart 文件，入口 `entry.dart:164`、`:171`，违反 0024 第 1 点。#297（第四章）已关闭未合并，第四章无入口。详见问题 2 |

另：第一章观测关、复习关、动画故事未做，与盘点一致。第六章概念关（#303，已合并，数据驱动）与第二章观测关（#286，已合并）为本次新增的两个条目，不在盘点之内，见问题 2。

### 化学（8 条）

| # | 功能（盘点状态） | 核对结论 | 依据 |
|---|---|---|---|
| H1 | 第一单元下落选择（有） | 完成 | 判题：`slices/u1_drop_select/u1_drop_select_page.dart:40` 调用 `q.isCorrect(option)`；入口：`entry.dart:186` |
| H2 | 第一单元仪器配对（在审，#301） | 完成（PR 已合并） | PR #301 于 2026-12-03 合并。判题：`slices/u1_match/u1_match_page.dart:56`；入口：`entry.dart:198`。新增 `content/chemistry_unit1_match_content.dart`（116 行 Dart 常量），见问题 6 |
| H3 | 第一、二单元 2★/3★ 内容（有） | **部分完成（Dart 常量，违反 0024）** | `content/chemistry_unit1_level2_content.dart`、`chemistry_unit1_level3_content.dart`、`chemistry_unit2_level2_content.dart`、`chemistry_unit2_level3_content.dart`。0024 第 3 点要求数据化，尚未完成。详见问题 6 |
| H4 | E1 收集方法选择（有） | 完成 | `slices/e1_collect_method/e1_page.dart` 使用 `QuizPage`；题库 6 题（`chemistry_content.dart` 中 `e1-q1`–`e1-q6`），满足 1★ 的 5 题门槛（`chemistry_scoring.dart:6–8`）。上一轮的题量问题已解决 |
| H5 | E2 过氧化氢制氧（有） | 完成 | `e2_h2o2_oxygen/e2_page.dart` 使用 `QuizPage`；题库 6 题。拖拽搭建未实现，页面注释已说明（第一版为学科内选择题） |
| H6 | E3 带火星木条检验（有） | 完成 | `e3_oxygen_test/e3_page.dart` 使用 `QuizPage`；题库 6 题（`e3-q1`–`e3-q6`）。题量问题已解决 |
| H7 | E4 木炭、铁丝燃烧（有，#262） | 完成（PR 已合并） | PR #262 于 2026-12-01 合并。`e4_charcoal_iron/e4_page.dart` 使用 `QuizPage`，题库 6 题，含安全提示 |
| H8 | 学习进度页、向导台词、3★ 复习（有，#282、#280、#291） | **部分完成（3★ 复习未启用）** | 进度页：`entry.dart:70`（#282，已合并）；向导台词：`entry.dart:239、263`（#280，已合并）；3★ 复习入口 `entry.dart:205` 已接，但 `config.dart:3` 中 `chemistryReviewInterval = null`，`entry.dart:53` 传入后，间隔未配置时 3★ 不启用。详见问题 7 |

另：「故事与人物」「第二单元其余切片」未做，与盘点一致。

### 共通（3 条）

| # | 功能（盘点状态） | 核对结论 | 依据 |
|---|---|---|---|
| S1 | 家长登录设计（有，#253，0019） | 完成（仅设计文档） | PR #253 于 2026-12-01 合并，文件 `docs/architecture/shared/identity.md`。这是设计，不含实现；盘点「未做」的「家长与学生登录开发」仍成立 |
| S2 | 学生登录草案、短信桩（有，未启用，#229、#240） | 完成（未启用） | #229 于 2026-12-01 合并（identity §8 草案）；#240 于 2026-12-01 合并：`services/identity/src/main/java/jidoraku/lelexue/identity/SmsSender.java`、`LocalLogSmsSender.java`，测试 `LocalLogSmsSenderTest.java`。与「未启用」一致 |
| S3 | hub 登记（有，#211、#239） | 完成 | `apps/hub/lib/registry.dart:36–58` 登记入口。#211 已关闭未合并，由 #239 替代（2026-11-30 合并） |

## 对盘点表的建议修改（待总监决定，不改原文）

1. 「在审」改为实际状态：#254、#265、#284、#292、#301、#262、#271、#288、#282、#280、#291、#229、#240、#239 已合并；#286、#296、#298 已于 2026-12-03 合并；#290 已合并但为空 PR；#297 已关闭未合并。
2. 物理「第一章应用关」从「未核实」改为「未完成（代码中不存在）」。
3. 物理「第三至五章概念关」改为「已合并，与 0024 冲突，待裁定」；「第二章应用关」改为「未完成（PR 为空）」；新增「第二章观测关（已合并）」「第六章概念关（已合并，数据驱动）」两行。
4. 英语「间隔复习」改为「部分完成（无界面，输入为空）」；英语「补救练习」改为「部分完成（不判对错）」；英语「Unit 2、3 清单」改为「已合并，内容未核对」。
5. 化学「3★ 复习」改为「部分完成（配置为空，未启用）」；化学「第一、二单元 2★/3★ 内容」改为「部分完成（Dart 常量，违反 0024）」；化学「E1、E3」的题量说明可删除（已 6 题）。
6. 数学「向导」「物理第二章概念关」注明为最小版/无通关判定。

## 需要总监或学科确认的事项

- 物理第三、五章概念关（#296、#298）已合并且为 Dart 题目，是否追认、改为数据文件或回退（需总监裁定，0024 相关）。
- 物理第二章观测关（#286）是否追认（属机制代码，但仍在 0024 第 5 点暂缓范围内）。
- 化学 #301 新增的 `chemistry_unit1_match_content.dart` 是否属于 0024 第 1 点「暂停新增」范围。
- 物理 physics.md 第 6.2 节列出的第一章「速度挑战、数据判读」在代码中未找到：请物理学科说明是否取消。
- 英语补救练习的通过规则：是否要求答对（见问题 4）。
- 英语 Unit 1 为 `failed`，仅内部试玩；Unit 2、3 未核对，上线前需核对（由英语学科 #190 继续）。
- 化学 3★ 间隔复习的复习间隔配置由谁下发（`config.dart` 注释写明由后台配置，#25 决定），目前未下发。

## 本次未完成的核对

- 数学、语文条目只做了文件存在与接入抽查，行号未逐行重读。
- 框架玩法（标「部分」）未核对。
- 未检查 origin 上的未合并分支（如 `origin/docs/inventory-verified`，194 个提交、PR #317 已关闭未合并）的内容，也未纳入结论。
