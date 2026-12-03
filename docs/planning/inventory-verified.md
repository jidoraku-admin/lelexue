# 游戏功能盘点核对表（2026-12-03，项目总监核对支线，第十八次复核）

- 对象：docs/architecture/game-feature-inventory.md 中状态为「有」「在审」「未核实」的 35 行（化学「学习进度页、向导台词、3★ 复习」一行拆为 3 项，共 37 项）。原表「框架玩法」行为「部分」，不在三种状态之内，单列（见第五节）。合计以 35 行计，化学 3 行合并计 1 行。
- 原表未改动。本文件是核对，不是验收；验收以总监按 stage:acceptance 执行为准。
- 基线：origin/main @ 570b634（2026-12-03）。所有代码路径与行号均以该基线为准。
- 方法：代码以 `git grep` 检查接线（页面构造、判题调用、数据加载）；PR 状态以 `gh api` 查询；设计依据取 docs/product、docs/decisions。未试玩，未核对题目的教学内容。
- 与前序复核的关系：第一至十七次复核的版本保留在本分支历史中（最近一版为 eeda570）。本次按 570b634 重新逐项核对，结论与前序版本不一致处见第六节。

## 一、结论

完成度分类：完成 / 部分完成 / 未完成 / 无法判定。

| 学科 | 项数 | 完成 | 部分完成 | 未完成 | 无法判定 |
|---|---|---|---|---|---|
| 英语 | 7 | 5 | 2 | 0 | 0 |
| 数学 | 3 | 1 | 2 | 0 | 0 |
| 语文 | 5 | 5 | 0 | 0 | 0 |
| 物理 | 9 | 5 | 1 | 3 | 0 |
| 化学 | 8 | 7 | 1 | 0 | 0 |
| 共通 | 3 | 2 | 1 | 0 | 0 |
| 合计 | 35 | 25 | 7 | 3 | 0 |

注：化学表中「学习进度页、向导台词、3★ 复习」为 1 行，因此化学为 8 行。

主要结论：

1. **物理第一章应用关不存在**：代码与设计文档中第一章均无独立应用关（见 2.1）。
2. **英语补救练习是页面外壳**：学生不论答对与否都能完成补救（见 2.2）。
3. **「有」的功能大多有真实判题**：除英语补救外，其余「有」项均有判题逻辑并已接入界面。
4. **盘点状态大量过期**：本次核实已合并的 PR 包括 #254、#265、#284、#292、#301、#306、#377、#300；#297 已关闭未合并；#290 已暂缓且无净差异。
5. **化学 3★ 复习仍不可用**：学科配置为空，复习队列恒为空（见 3.5 H8）。

## 二、重点核对项

### 2.1 物理第一章应用关是否存在

**结论：代码中不存在；设计文档中第一章也没有独立应用关。**

- 代码：`apps/physics/lib/entry.dart:50-56` 的 `_pageFor` 只有 P1–P4；`entry.dart:120` 为第一章 Boss；`entry.dart:126-141` 的数据关卡入口仅来自 `assets/data/levels.json`，当前只登记第二章概念关。没有任何页面或数据以「应用」命名。
- `apps/physics/lib/p2_speed_page.dart:127` 显示「达到 2★（应用）」，这是 P2 的星级判定口径（`mastery_settlement.dart:31、48`），不是独立关卡。
- 设计：`docs/product/physics.md` 第 2.2 节规定每章「概念关 → 观测关 → 应用关 → 复习关」，但第 6.4 节对第一章的映射只列「P1–P4、速度挑战、数据判读」。
- 因此应用关在设计与代码中都没有落点。P4「选择参照物」（场景选择）是否承担应用关的功能，需物理对话与总监确认。第一章观测关、复习关同样不存在，与盘点「未做」一致。

### 2.2 有判题逻辑还是页面外壳

| 学科 | 功能 | 判题依据 | 判定 |
|---|---|---|---|
| 英语 | 下落、配对、猜测、UNO | `domain/falling_round.dart:56 hit`；`domain/match_game.dart:59 flip`；`domain/twenty_questions.dart:51、62`；`domain/word_uno.dart:93 play`，均被页面调用 | 非外壳 |
| 英语 | 关卡与验收 | `domain/level_run.dart:40 answer` 比对 `q.answer`；`domain/unit_acceptance.dart:52` 以 9/10 判通过；`ui/acceptance_page.dart:114-115` | 非外壳 |
| 英语 | 补救练习 | `ui/remediation_page.dart:94-125` 只保存学生选项，不与 `Question.answer`（`domain/unit.dart:37`）比对；`_complete`（:46-49）清空补救 | **外壳** |
| 数学 | 第一单元 | `unit01/judge.dart:29-32`；`unit01/unit01_page.dart:33-34` | 非外壳 |
| 语文 | 四个练习 | `domain/match_session.dart:66`、`radical_pick_session.dart:87`、`sentence_fill_session.dart:94`、`reading_session.dart:87` | 非外壳 |
| 物理 | P1–P4、Boss | `first_slice_questions.dart:34-36`、`core/speed_answer.dart:66`、`p3_uniform_page.dart:60`、`p4_frame_questions.dart:17`、`ch01_boss_logic.dart:43、70` | 非外壳 |
| 化学 | E1–E4、第一单元 | `slices/quiz_page.dart:48 q.isCorrect`（E1–E4 委托此页）；`u1_drop_select_page.dart:40`；`u1_match_page.dart:56` | 非外壳 |

## 三、逐项核对

### 3.1 英语（apps/english）

| 编号 | 功能 | 盘点标记 | 完成度 | 依据与说明 |
|---|---|---|---|---|
| E1 | 练习引擎与题型（下落、配对、猜测、UNO） | 有 | 完成 | 判题见 2.2；页面 `ui/falling_game_page.dart:110、126`、`ui/match_game_page.dart:55`、`ui/guess_game_page.dart:48`、`ui/word_uno_page.dart:57`；入口 `ui/game_hub_page.dart` |
| E2 | 单元地图与关卡 | 有 | 完成 | `ui/level_page.dart:56 run.answer(i)`；`domain/progress.dart:240 isUnlocked` 逐关解锁；`ui/unit_map_page.dart:122` 验收入口 |
| E3 | 单元验收与 90% 门槛 | 有 | 完成 | `domain/unit_acceptance.dart:52`（`correct*10 >= total*9`）；`ui/acceptance_page.dart:114-115`；测试 `test/unit_acceptance_test.dart`。`unit_acceptance.dart:7` 的 `acceptancePassRate` 常量未被引用，行为由第 52 行决定 |
| E4 | 补救练习 | 有 | **部分完成（外壳，不判题）** | 作答只记录选项（`remediation_page.dart:94-125`）；`_complete`（:46-49）调用 `finishAcceptanceRemediation`（`progress.dart:234`）清空补救，学生答错也能完成。补救完成后可再次挑战验收（`progress.dart:` 注释「非空时不可再次验收」）。需英语对话修复 |
| E5 | 间隔复习 | 有（已合并） | **部分完成** | 调度与测试存在：`domain/spaced_review.dart:7、10、53、71`，`test/spaced_review_test.dart`。`apps/english/lib` 中无页面或其他文件引用 `spaced_review.dart`（`git grep` 无结果），学生端不可见 |
| E6 | 解锁下一单元首关 | 在审（#254） | **完成** | #254 已于 2026-12-01 合并。`domain/progress.dart:93、237`（`acceptancePassed` / `markAcceptancePassed`）；`ui/unit_list_page.dart:38` 读取上一单元通过状态 |
| E7 | Unit 2、3 知识点清单与验收入口 | 在审（#265，#190 继续） | **完成（功能）** | #265 已于 2026-12-01 合并。`assets/data/unit2.json`、`unit3.json` 各 20 个条目；入口复用 `ui/unit_map_page.dart:122`。注意：`assets/data/index.json:13、19` 中两单元 `validation` 为 `not_checked`，上线前须核对；#190 为开放 issue，不是 PR |

### 3.2 数学（apps/math）

| 编号 | 功能 | 盘点标记 | 完成度 | 依据与说明 |
|---|---|---|---|---|
| M1 | 第一单元游戏（unit01） | 有 | 完成 | 判题 `unit01/judge.dart:29-32`；页面 `unit01/unit01_page.dart:33-34`；题库 `assets/data/math-g3-unit01-items.json`（数据化）。题量较少，是否满足第一单元游戏量需数学确认 |
| M2 | 等级解锁与第 2 岛入口 | 在审（#284） | **部分完成** | #284 已于 2026-12-02 合并。解锁门槛为占位值（`unlock/island_unlock.dart`，第 2 岛所需等级 2）；经验与等级「仅本次会话内累计，持久化待数据平台接入」（`apps/math/lib/entry.dart:47` 注释），重开即归零，因此等级解锁在真实使用中无法稳定生效。入口页 `unlock/island_entry_page.dart` 已接入（`entry.dart:115`）。第 2 岛内容未做，与盘点一致 |
| M3 | 向导 | 有 | **部分完成** | 仅一句开场白（`unit01_page.dart:75`）和答错时的观察角度提示（`judge.dart:21` 的 `hint`，`unit01_page.dart:37-41`）。无多步引导 |

### 3.3 语文（apps/chinese）

| 编号 | 功能 | 盘点标记 | 完成度 | 依据与说明 |
|---|---|---|---|---|
| C1 | 字与拼音配对 | 有 | 完成 | `domain/match_session.dart:66`；`ui/match_page.dart:40`；`entry.dart:89`。拼音与偏旁尚未逐字核对（前序记录），上线前须完成 |
| C2 | 偏旁选字 | 有 | 完成 | `domain/radical_pick_session.dart:87`；`ui/radical_pick_page.dart:36`；`entry.dart:101` |
| C3 | 句中选词填空 | 有 | 完成 | `domain/sentence_fill_session.dart:94`；`ui/sentence_fill_page.dart:40`；`entry.dart:126` |
| C4 | 阅读选择题 | 有 | 完成 | `domain/reading_session.dart:87`；`ui/reading_page.dart:41`；`entry.dart:113`。题量偏少（第一单元阅读数据 3 题，前序记录） |
| C5 | 举一反三选词迁移 | 在审（#292） | **完成** | #292 已于 2026-12-02 合并。`domain/sentence_fill_adapter.dart:20 buildTransferConfig`；`domain/chinese_unit1_adapter.dart:84` 读取 `stepTransfer`；`entry.dart:138-140` 接入 |

### 3.4 物理（apps/physics）

| 编号 | 功能 | 盘点标记 | 完成度 | 依据与说明 |
|---|---|---|---|---|
| P1 | 第一章 P1 刻度尺读数（首关） | 有 | 完成 | `first_slice_questions.dart:34-36` 调用 `core/readings.dart:16 isCorrectRulerLength`（容差 0.02 cm）；`main.dart:46-47` 提交；`entry.dart:50` 接入。题目为 Dart 常量（0024 未整改，见第四节） |
| P2 | 第一章 P2–P4（速度、匀速变速、参照物） | 有 | 完成 | P2 `core/speed_answer.dart:66 judgeSpeedAnswer`（相对误差 2%、单位校验），`p2_speed_page.dart:33-34`；P3 `p3_uniform_page.dart:60`；P4 `p4_frame_questions.dart:17`、`p4_frame_page.dart:42`；`entry.dart:52-56` 接入。题目为 Dart 常量 |
| P3 | 第一章章 Boss 与补救 | 有 | 完成 | `ch01_boss_logic.dart:43、70` 判定；`:93-94 remediationFor` 补救需全部答对；`ch01_boss_page.dart` 状态机；`ch01_boss_questions.dart` 12 题；`entry.dart:120` 接入。**注意**：Boss 通过不解锁下一章，且 Boss 与第二章概念关两个按钮均无 `isUnlocked` 判断（`entry.dart:96-141`），可直接进入（前序记录，本次已对照第 96–141 行核实） |
| P4 | 第一章徽章预览、闯关顺序 | 有（#288） | **部分完成（会话内）** | #288 已于 2026-12-02 合并。`core/slice_progress.dart:19-23` 顺序解锁，`:27` 徽章判定；`entry.dart:38-60` 维护进度，**进度为页面状态，退出即丢失**。与数学、化学的会话内问题一致，判为部分完成 |
| P5 | 灯灯引导 | 有（#271） | 完成 | #271 已于 2026-12-01 合并。`main.dart:36、54-57、91`；`p4_frame_page.dart:42-43`；`p3_uniform_questions.dart:33` 等 |
| P6 | 第一章应用关 | 未核实 | **未完成（代码中不存在）** | 见 2.1。归属需物理确认 |
| P7 | 第二章概念关 | 有（盘点写 `ch02_sound_concept_page`） | **完成（页面名有误）** | 实际为数据驱动：`assets/data/ch02-sound-concept.json`（5 道选择题）、`assets/data/levels.json:3-8` 登记、`entry.dart:65-78` 以 `ChoiceLevelPage` 打开、`data/choice_level.dart:30 judge` 判题。数据化由 #306 完成（2026-12-03 合并），符合 0024。`ch02_sound_concept_page` 不存在，盘点应修正 |
| P8 | 第三至五章概念关 | 在审（#296、#297、#298） | **未完成** | `main` 中无第三至五章代码与数据。#297 已于 2026-12-02 关闭未合并。#296、#298 仍开放，新增的是 Dart 常量（`ch03_temperature_questions.dart`、`ch05_lens_concept_questions.dart`），与 0024「暂停新增按章 Dart 内容」冲突 |
| P9 | 第二章应用关 | 在审（#290） | **未完成（已暂缓，无净差异）** | #290 分支头 `b283621`「撤回第二章应用关题目常量，依据 0024 暂缓」；`gh api` 显示 `changed_files: 0`；`compare main...feat/physics-issue-5-ch02-sound-use` 文件列表为空 |

### 3.5 化学（apps/chemistry）

| 编号 | 功能 | 盘点标记 | 完成度 | 依据与说明 |
|---|---|---|---|---|
| H1 | 第一单元下落选择 | 有 | 完成 | `slices/u1_drop_select/u1_drop_select_page.dart:40` 判定；`entry.dart:186` 接入。题目仍为 Dart 常量（`content/chemistry_unit1_drop_content.dart`） |
| H2 | 第一单元仪器配对 | 在审（#301） | **完成（已合并，已数据化）** | #301 已于 2026-12-03 合并。`slices/u1_match/u1_match_page.dart:56、104` 判定；题目为 `assets/data/unit1_match.json`（`content/chemistry_unit1_match_content.dart:9-12`），符合 0024；`entry.dart:198` 经 `U1MatchLoader` 接入 |
| H3 | 第一、二单元 2★/3★ 内容 | 有 | **完成（违反 0024）** | 内容接入：`entry.dart:8-12、135-174、224-240`。但 `content/chemistry_unit1_level2_content.dart`、`unit1_level3`、`unit2_level2`、`unit2_level3` 与 `chemistry_unit1_content.dart` 均为 Dart 常量（各 12 或 24 题）。#327 拟迁移第一单元 1★–3★ 题目（open，未合并） |
| H4 | E1 收集方法选择 | 有 | 完成 | `slices/e1_collect_method/e1_page.dart` 委托 `slices/quiz_page.dart:48` |
| H5 | E2 过氧化氢制氧 | 有 | 完成（拖拽未做） | `e2_page.dart` 为现象预测选择题（#197 决定，学科内第一版）。拖拽搭建未实现，与盘点一致 |
| H6 | E3 带火星木条检验 | 有 | 完成 | `e3_page.dart` 委托 `quiz_page.dart`；`entry.dart:92` 接入 |
| H7 | E4 木炭、铁丝燃烧 | 有（#262） | 完成 | #262 已于 2026-12-01 合并。`e4_page.dart` 委托 `quiz_page.dart`；`entry.dart:99` 接入 |
| H8 | 学习进度页、向导台词、3★ 复习 | 有（#282、#280、#291） | **部分完成** | 三部分分述：(a) 进度页：`slices/progress_page.dart:8` 注释「进度只保留在本次打开期间；持久化依赖数据平台（#92）」，判部分完成；(b) 向导台词：`quiz_page.dart:3、15`、`u1_match_page.dart:111` 接入，完成；(c) 3★ 复习：`config.dart:3` 的 `chemistryReviewInterval = null`，`scoring/review_schedule.dart:17` 与 `review_queue.dart:17` 使未配置时队列恒为空，3★ 不会出现。#377 已于 2026-12-03 合并（复查页与入口），但入口依赖队列，仍不可达 |

### 3.6 共通（packages/shared、services/identity、apps/hub）

| 编号 | 功能 | 盘点标记 | 完成度 | 依据与说明 |
|---|---|---|---|---|
| S1 | 家长登录设计 | 有（#253，0019） | 完成（设计层） | #253 已于 2026-12-01 合并。`docs/decisions/0019-parent-login-password-2026-12-02.md`；`docs/architecture/shared/identity.md` 第 9 节（标注「草案，未启用」） |
| S2 | 学生登录草案、短信桩 | 有（未启用）（#229、#240） | **部分完成** | 草案：`identity.md` 第 8 节（「草案，未启用」）。短信桩：`services/identity/src/main/java/jidoraku/lelexue/identity/LocalLogSmsSender.java:13` 仅被自身测试引用（`LocalLogSmsSenderTest.java:10`），没有服务注入。学生登录依 0028 于 2027-01-02 开放 |
| S3 | hub 登记 | 有（#211、#239） | 完成 | `apps/hub/lib/registry.dart` 登记五学科入口；各学科 `entry.dart` 均导出 `buildSubjectEntry`。#211 已关闭未合并，由 #239（2026-11-30 合并）替代 |

## 四、与盘点原表不一致、需修正的内容

以下建议由总监在审核后按 CLAUDE.md 决定分级处理。本 PR 不修改 `game-feature-inventory.md`。

1. **已合并（原表标在审）**：E6 #254、E7 #265、M2 #284、C5 #292、H2 #301、P4 #288、P5 #271、H7 #262、H8 #282 #280 #291、S1 #253、S2 #229 #240。
2. **已关闭未合并**：P8 中的 #297。#211 已关闭，由 #239 替代。
3. **已暂缓、无净差异**：P9 #290。
4. **页面名有误**：P7 `ch02_sound_concept_page` 不存在，应改为数据驱动的 `ChoiceLevelPage` 与 `ch02-sound-concept.json`（#306）。
5. **「有」但实质未完成或不可用**：E4 英语补救（不判题）、E5 英语间隔复习（学生端不可见）、H8 中 3★ 复习（学科配置为空）、S2 短信桩（未接入）、M3 向导（仅开场白与提示）。
6. **会话内、未持久化**：M2 数学等级、P4 物理徽章、H8 化学进度。三者均依赖数据平台（#92）。
7. **「未做」但代码已存在（超出本次 35 项，仅记录）**：英语每日学习计划 `apps/english/lib/domain/daily_plan.dart`、`data/daily_plan_store.dart`（#321 已合并）；英语埋点 `domain/analytics.dart`、`data/analytics_recorder.dart`（#320 已合并，已在 remediation、level、acceptance、unit_list 页面调用）。盘点引用的 #269 实为「【总监】剩余工作盘点」issue，不是认领单，应修正。

## 五、框架（单列，原状态「部分」）

| 功能 | 核对结论 | 依据 |
|---|---|---|
| 框架玩法（配对、下落选择、出牌、猜测） | 部分完成 | `packages/shared/lib/game_kit/game_kit.dart` 只定义接口（文件头注明「不含实现」）。仅语文引用（apps/chinese）；英语、数学、物理、化学各自实现，未接入共通框架 |

## 六、与前序复核的差异

| 项目 | 前序版本（eeda570） | 本次（570b634） | 依据 |
|---|---|---|---|
| #301 仪器配对 | 在审待合并 | 已合并，且已数据化 | `gh api` merged_at 2026-12-03T09:57:08Z；`unit1_match.json` 在 main |
| 物理第二章概念关 | Dart 常量（问题 10） | 数据驱动，已合并 | #306 合并；`assets/data/ch02-sound-concept.json`、`levels.json` |
| 物理入口 ch02/Boss | 无解锁判断（问题 12、22） | 一致 | `entry.dart:96-141` |
| 数学等级 | 部分完成（占位门槛、会话内） | 部分完成（同前） | `apps/math/lib/entry.dart:47` |
| 化学进度页 | 部分完成（会话内） | 部分完成（同前） | `progress_page.dart:8` |
| 化学 3★ 复习 | `recordReview` 无调用方，3★ 无法达到 | 复查页与入口已合并（#377），但学科配置为空，队列恒空 | `entry.dart:216`；`config.dart:3` |
| 英语 Unit 1 validation | — | `failed: 见 #44 待核对` | `assets/data/index.json:7` |
| 英语 Unit 2、3 validation | — | `not_checked` | `assets/data/index.json:13、19` |

## 七、前序复核中仍需总监关注、本次未重新验证的问题

以下内容来自第一至十七次复核（见 eeda570），本次未逐项重验，仅列出供总监对照：

1. **0025 冻结条款**：第二单元及以后只允许数据导入；第二单元现有代码（化学 E1–E4、2★/3★ 内容）暂停新增。物理第二章起的新切片（#290、#296、#298、#286）同属冻结范围。#190、#286 是否暂停需总监决定。
2. **0024 数据化的存量**：物理 P1–P4 与 Boss 题目仍为 Dart 常量（`first_slice_questions.dart`、`p2_speed_questions.dart`、`p3_uniform_questions.dart`、`p4_frame_questions.dart`、`ch01_boss_questions.dart`）；化学第一单元 1★–3★、第二单元 2★/3★ 仍为 Dart 常量。#327（化学第一单元数据化，open）待合并。
3. **化学设计与代码不一致**：`docs/product/chemistry.md` 对 E4 写「首版不做」而 #262 已实现；E3 设计要求「预测后看真实结果」，`quiz_page.dart` 未见结果环节；E2 设计表仍写「拖拽搭建」。需总监决定。
4. **英语补救的判题规则**：若改为「答错需重练」属中事，需总监决定。
5. **物理 Boss 章间解锁**：`docs/product/physics.md` 第 2.2 节规定 Boss「通过后解锁下一章」，当前未实现（本次已在 P3 核实入口无判断）。
6. **英语 90% 常量**：`acceptancePassRate` 未被引用，建议合并为同一处定义（小事）。
7. **身份服务**：已有家长建档、学生绑定、席位与权益接口；没有口令、登录、会话接口。盘点「家长与学生登录开发：未做」属实，#322 仅合并了凭证类与单测，未接入服务。
8. **英语与数学第一单元的核对状态**：英语 Unit 1 `validation` 为 `failed`；数学第一单元题目注明「未经数学复核」。上线前的核对状态需总监确认。
9. **物理第一章「速度挑战、数据判读」**：`docs/product/physics.md` 第 6.2 节列为第一章关卡，代码中未找到（前序记录），需物理确认第一章完整清单。

## 八、未核实事项

- 未试玩，「完成」指代码路径存在、判题已接线，不代表界面体验通过。
- 题目的教学正确性、拼音与偏旁逐字核对、教研抽查未做。
- 化学答案选项分布（前序记录：`chemistry_content.dart` 中 `answerIndex` 为 0 的题目多于 1 的题目）仅为统计观察，不作为质量结论。
- 未核实 PR 中的题目内容（#296、#298、#327）是否符合 0024 之外的其他要求。

## 九、核对方法

- 工作区：`git fetch origin && git reset --hard origin/main`，基线 570b634。
- PR 状态：`gh api repos/jidoraku-admin/lelexue/pulls/{n}`、`pulls/{n}/files`；分支比对：`gh api repos/jidoraku-admin/lelexue/compare/main...{branch}`。
- 代码接线：`git grep`（页面构造、判题调用、资源加载路径）。
