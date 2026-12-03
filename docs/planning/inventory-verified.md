# 游戏功能盘点核对结果（2026-12-03，项目总监核对支线）

依据：docs/architecture/game-feature-inventory.md（2026-12-02 盘点，原文未改动）。
范围：盘点中标记为「有」「在审」「未核实」的全部行，共 35 行（其中「有」27 行、「在审」7 行、「未核实」1 行）。
方法：2026-12-03 main（c8e7893）静态核对——读取 apps/*/lib 对应文件、判题函数与调用点、入口路由，并用 gh api 核对 PR 状态与文件。未运行 flutter test / analyze，「完成」表示代码与判题逻辑存在且已接入入口，不代表运行时通过。

完成度口径：
- 完成：页面、判题逻辑、入口三者齐全。
- 部分完成：有逻辑或页面，但缺接入、缺门槛、缺持久化或功能未启用。
- 未完成：在审但未合并、或代码为空/违反决定。
- 未做：代码与设计均不存在。
- 无法判定：需运行时或真人验证。

## 一、总体结论

1. 物理第一章应用关不存在。代码中没有对应页面、题目文件或入口；设计文档 docs/product/physics.md §6.4 无第一章应用关条目；docs/planning/wbs-physics.md 的 PH-112-a 至 c 均为「未做；未定稿」。须先由总监定稿，才能开发。
2. 「有」的功能中，除下列三项外，均有真实判题逻辑，并非只有页面外壳：英语间隔复习（只有纯逻辑，未接入）、化学 3★ 复习（已写逻辑但间隔配置为 null，未启用）、化学学习进度页（只读，依据掌握事件计算）。
3. 盘点与代码不一致的地方共 8 处（见第三节），其中英语每日计划与埋点、共通登录被盘点标为「未做」，但仓库中已有代码。
4. 在审项中，物理 #290 是空 PR（0 个文件变更）；物理 #296、#298 与化学 #301 以 Dart 常量形式新增内容，与决定 0024「暂停新增按章或按单元的内容代码」冲突，建议总监裁定而非直接合并。
5. 多个学科的进度（英语、数学的 XP 与掌握度、物理闯关进度、化学学习进度）只保留在内存中，未见持久化代码。盘点未注明这一点，影响「完成」的实际含义。

## 二、逐项核对

### 英语

| 编号 | 功能 | 盘点标记 | 核实完成度 | 依据 |
|---|---|---|---|---|
| EN-01 | 练习引擎与题型（下落、配对、猜测、UNO） | 有 | 完成 | 判题：apps/english/lib/domain/falling_round.dart:56 `hit()`；word_uno.dart:93 `play()`；twenty_questions.dart:51、62 `ask()` / `guess()`；match_game.dart 配对。接入：ui/falling_game_page.dart:120-140，ui/game_hub_page.dart:21-39 |
| EN-02 | 单元地图与关卡 | 有 | 完成 | ui/unit_map_page.dart（391 行）、ui/level_page.dart（444 行）；判分 domain/level_run.dart:76 `passed = score >= level.passRate`；通过线显示 unit_map_page.dart:344 |
| EN-03 | 单元验收与 90% 门槛 | 有 | 完成 | domain/unit_acceptance.dart:52 `passed = correct*10 >= total*9`；ui/acceptance_page.dart:115-126 分支处理；解锁门槛 domain/acceptance_gate.dart:7（单元内全部知识点达 2★） |
| EN-04 | 补救练习 | 有 | 完成 | ui/remediation_page.dart（164 行）；acceptance_page.dart:119 `startAcceptanceRemediation`；acceptance_page.dart:73、194 补救未完成时不可再验收 |
| EN-05 | 间隔复习 | 有（已合并） | **部分完成（仅纯逻辑）** | domain/spaced_review.dart 定义间隔 [1,3,7,15] 天与 `ReviewSchedule.review()`。全仓库检索 `ReviewSchedule` / `spaced_review`，只命中该文件本身：无 UI 入口、无存储、无调度调用。盘点的「有」应改为「逻辑已合并，未接入」 |

| 编号 | 功能 | 盘点标记 | 核实完成度 | 依据 |
|---|---|---|---|---|
| EN-06 | 解锁下一单元首关 | 在审（#254） | **完成（PR 已合并）** | PR #254 merged=true。写入：acceptance_page.dart:122 `markAcceptancePassed()` 后存档；读取：ui/unit_list_page.dart:30-38 `_firstLevelLocked` 检查上一单元 `acceptancePassed`。测试：apps/english/test/acceptance_unlock_test.dart |
| EN-07 | Unit 2、3 知识点清单与验收入口 | 在审（#265 已合并，#190 继续） | **完成（PR 已合并）** | PR #265 merged=true。数据：apps/english/assets/data/unit2.json、unit3.json 存在；验收入口：unit_map_page.dart:139 挂载 AcceptancePage。#190 为 open issue，不影响本行 |

### 数学

| 编号 | 功能 | 盘点标记 | 核实完成度 | 依据 |
|---|---|---|---|---|
| MA-01 | 第一单元游戏（unit01） | 有 | 完成（判题）；进度未持久化 | 判题：apps/math/lib/unit01/judge.dart:21-25 `judgeChoice`（所选须属于选项且等于答案）；记录与反馈：unit01/unit01_page.dart:34-39 `_tracker.record`。未见 store / SharedPreferences 相关代码（apps/math/lib 内无 store 引用） |
| MA-02 | 向导（视视） | 有 | 完成（仅第一单元文本提示） | unit01_page.dart:41 答错时使用题目 `hint` 字段，缺省为「别着急，换个角度再看一次」；开场文案 unit01_page.dart:75。向导不做其他流程 |
| MA-03 | 等级解锁与第 2 岛入口 | 在审（#284 已合并） | **完成（PR 已合并；门槛为占位值）** | PR #284 merged=true。解锁表 apps/math/lib/unlock/island_unlock.dart:25-41（第 2 岛需等级 2，文件注释标明为后台配置占位）；入口 unlock/island_entry_page.dart，挂载 entry.dart:112-116。等级计算 xp/xp_ledger.dart:30 `level`，XP 仅在内存中，未见持久化 |
| MA-04 | 第 2 岛内容 | 未做 | 未做（核对一致） | apps/math/lib 中仅有入口页与解锁表，无第 2 岛题目数据 |

### 语文

| 编号 | 功能 | 盘点标记 | 核实完成度 | 依据 |
|---|---|---|---|---|
| ZH-01 | 字与拼音配对 | 有 | 完成 | 判题：apps/chinese/lib/domain/match_session.dart:66-79（`left.id == right.id`）；界面：ui/match_page.dart:41；入口 entry.dart:89 |
| ZH-02 | 偏旁选字 | 有 | 完成 | 判题：domain/radical_pick_session.dart:87-99；题源 domain/radical_pick_adapter.dart:3（取自 stepB_cardplay 卡片）；入口 entry.dart:101 |
| ZH-03 | 句中选词填空 | 有 | 完成 | 判题：domain/sentence_fill_session.dart:94-106；入口 entry.dart:126 |
| ZH-04 | 阅读选择题 | 有 | 完成 | 判题：domain/reading_session.dart:86-91（`optionIndex == answerIndex`）；入口 entry.dart:113 |
| ZH-05 | 举一反三选词迁移 | 在审（#292） | **完成（PR 已合并）** | PR #292 merged=true。入口 entry.dart:138-144「第三步 举一反三」；配置 domain/sentence_fill_adapter.dart:20 `buildTransferConfig`；测试 apps/chinese/test/sentence_fill_test.dart:39-41 核对题数 |
| ZH-06 | 词语接龙（出牌） | 未做 | 未做（核对一致） | 全仓库无出牌机制页面；radical_pick_adapter.dart 仅把接龙卡片的偏旁用作「偏旁选字」题干，不是出牌玩法 |
| ZH-07 | 剧情正文与可试玩原型 | 未做 | 未做（核对一致） | 无对应代码 |

### 物理

| 编号 | 功能 | 盘点标记 | 核实完成度 | 依据 |
|---|---|---|---|---|
| PH-01 | 第一章 P1 刻度尺读数（首关） | 有 | 完成 | 判题：apps/physics/lib/first_slice_questions.dart:34 `judgeQuestion`；调用 main.dart:47；入口 entry.dart:47 `FirstSlicePage` |
| PH-02 | 第一章 P2–P4 | 有 | 完成 | P2 判题 core/speed_answer.dart:79 `judgeSpeedAnswer`（2% 相对容差，含单位判定），调用 p2_speed_page.dart:34-40；P3 判题 p3_uniform_questions.dart:28 `judge`，调用 p3_uniform_page.dart:60；P4 判题 p4_frame_questions.dart:17，调用 p4_frame_page.dart:59 |
| PH-03 | 第一章章 Boss 与补救 | 有 | 完成（判题）；通过结果未写回闯关进度 | Boss 逻辑 ch01_boss_logic.dart:59-63 `passed = finished && damage >= bossPassDamage`；补救 ch01_boss_page.dart:185-235。但入口 entry.dart:101-106 直接 push 页面，不读取通过结果，Boss 通过不影响任何解锁 |
| PH-04 | 第一章徽章预览、闯关顺序 | 有 | 部分完成 | 顺序解锁 core/slice_progress.dart:22-31（P1→P4）；徽章仅本地预览，entry.dart:91-92 文案「本地预览，尚未上报」；闯关进度只在内存中（entry.dart:36）。掌握事件未发布 |
| PH-05 | 灯灯引导 | 有（#271 已合并） | 完成 | main.dart 中 `_introDismissed`（约 main.dart:95）与首次正确反馈文案（main.dart:52-57）；PR #271 merged=true |
| PH-06 | 第二章概念关 | 有 | 部分完成 | 判题 ch02_sound_concept_questions.dart:18 `judge`，调用 ch02_sound_concept_page.dart:30、59；结束页仅显示「答对 x/y」（ch02_sound_concept_page.dart:94-97），无通过门槛、无进度写回；入口 entry.dart:95-99 直接 push。内容为 Dart 常量，属决定 0024 接受的已有代码 |
| PH-07 | 第一章应用关 | 未核实 | **未做（不存在，且未定稿）** | 应用关页面、题目文件与入口均不存在（apps/physics/lib 无对应文件；entry.dart 无对应按钮）。docs/product/physics.md §6.4 无第一章应用关条目；docs/planning/wbs-physics.md PH-112-a「未做；未定稿」，PH-112-b、PH-112-c「未做」。应用关须总监定稿后方可开发（CLAUDE.md 硬性规则 1） |
| PH-08 | 第三至五章概念关 | 在审（#296、#297、#298） | **未完成** | #296 open，#298 open，#297 closed 且 merged=false（盘点写「在审」已过时）。三者均为 Dart 常量与页面（ch03_temperature_questions.dart、ch04_color_concept_questions.dart、ch05_lens_concept_questions.dart 等），与 0024「暂停新增按章内容代码」冲突；wbs-physics.md 将 #298 标为「冻结，属违规」。建议总监裁定不合并 |
| PH-09 | 第二章应用关 | 在审（#290） | **未完成（空 PR）** | PR #290 changed_files=0、additions=0、deletions=0，head 为 b283621，与 main 无差异。wbs-physics.md PH-203 标注「改动已于 b283621 清空；总监裁定保持开放」 |

补充（盘点未列，但与物理核对相关）：第一章观测关、复习关在代码中均不存在，与盘点「未做」一致。

### 化学

| 编号 | 功能 | 盘点标记 | 核实完成度 | 依据 |
|---|---|---|---|---|
| CH-01 | 第一单元下落选择 | 有 | 完成 | 判题：apps/chemistry/lib/slices/u1_drop_select/u1_drop_select_page.dart:40-49（`q.isCorrect` + `scoring.recordAnswer`）；入口 entry.dart:182 |
| CH-02 | 第一、二单元 2★/3★ 内容 | 有 | 完成（内容）；形式待数据化 | 题目模型 content/question.dart:31 `isCorrect`；题量：chemistry_unit1_level2_content.dart 12 题、level3 12 题，chemistry_unit2_level2_content.dart 24 题、level3 24 题。内容以 Dart 文件写入，属决定 0024 指出的违规形式，待数据化 |
| CH-03 | E1 收集方法选择 | 有 | 完成 | slices/e1_collect_method/e1_page.dart:8-17 → QuizPage；quiz_page.dart:48 `q.isCorrect(option)` 并调用 `scoring.recordAnswer`（quiz_page.dart:49-53） |
| CH-04 | E2 过氧化氢制氧 | 有（拖拽未实现） | 部分完成 | 第一版为选择题判题（e2_page.dart 使用 QuizPage 与 e2Questions）；e2_page.dart:7-10 注释明示拖拽搭建待框架第二批，未实现。与盘点一致 |
| CH-05 | E3 氧气检验（现象预测） | 有 | 完成 | e3_page.dart:8-17 → QuizPage，判题同 quiz_page.dart:48 |
| CH-06 | E4 木炭、铁丝燃烧 | 有（#262 已合并） | 完成 | e4_page.dart:10-24 → QuizPage；PR #262 merged=true |
| CH-07 | 学习进度页 | 有 | 部分完成（只读，未持久化） | slices/progress_page.dart:4-8 注释「进度只保留在本次打开期间；持久化依赖数据平台发布（#92）」；数据来源 scoring（掌握事件）。PR #282 merged=true |
| CH-08 | 向导台词（烧杯、氧博士） | 有（#280 已合并） | 完成 | content/chemistry_guide.dart 被 slices/quiz_page.dart:3、u1_drop_select_page.dart:3、entry.dart:5 引用；PR #280 merged=true |
| CH-09 | 3★ 间隔复习 | 有（#291 已合并） | **部分完成（已写逻辑，功能未启用）** | scoring/review_schedule.dart 的到期判断完整；但 apps/chemistry/lib/config.dart:2 `chemistryReviewInterval = null`，文件注释写明未配置时 3★ 不启用。盘点的「有」应改为「未启用（等待后台配置间隔）」 |

| 编号 | 功能 | 盘点标记 | 核实完成度 | 依据 |
|---|---|---|---|---|
| CH-10 | 第一单元仪器配对 | 在审（#301） | **未完成（在审）** | PR #301 open。新增 apps/chemistry/lib/content/chemistry_unit1_match_content.dart（116 行）与 slices/u1_match/u1_match_page.dart（252 行）。新增按单元的 Dart 内容文件与决定 0024「暂停新增按单元内容代码」冲突，需总监裁定 |

### 共通

| 编号 | 功能 | 盘点标记 | 核实完成度 | 依据 |
|---|---|---|---|---|
| SH-01 | 家长登录设计 | 有（#253，0019） | 完成（设计） | PR #253 merged=true；设计位于 docs/architecture/shared/identity.md |
| SH-02 | 学生登录草案、短信桩 | 有（未启用） | 完成（按「未启用」标注） | 短信桩：services/identity/src/main/java/jidoraku/lelexue/identity/LocalLogSmsSender.java 与 SmsSender.java 存在，PR #240 merged=true；SmsSender 仅被测试引用（LocalLogSmsSenderTest.java），未被任何服务调用，「未启用」属实。学生登录草案：PR #229 merged=true，docs/architecture/shared/identity.md 含学生登录内容 |
| SH-03 | hub 登记 | 有 | 完成 | apps/hub/lib/registry.dart 登记 english、math、chinese、physics、chemistry 五科入口（第 7–27 行）；PR #239 merged=true。PR #211 为 merged=false 且已关闭，由 #239 替代，盘点引用 #211 应更正 |

## 三、盘点与代码不一致之处（建议更正，本 PR 不改原盘点）

| 序号 | 盘点写法 | 核实结果 |
|---|---|---|
| 1 | 英语「间隔复习：有，已合并」 | 仅有纯逻辑（spaced_review.dart），无 UI、无调用，应为「部分完成」 |
| 2 | 英语「每日学习计划：未做，#269 待认领」 | 已有 domain/daily_plan.dart 与 data/daily_plan_store.dart，PR #321（每日学习计划）merged=true；但未接入 UI，应为「部分完成」 |
| 3 | 英语「埋点：未做」 | 已有 data/analytics_recorder.dart（本地队列，SharedPreferences）与各页面 track 调用（level_page、acceptance_page、remediation_page、unit_list_page）；未见上报或 flush 代码（`pending()` 仅读取）。应为「部分完成：本地记录，未上报」 |
| 4 | 共通「家长与学生登录开发：未做」 | PR #322（口令哈希、规则与失败锁定）merged=true，services/identity 中有 PasswordHasher、CredentialRules、LoginLockout；但 IdentityService 与 IdentityController 未暴露登录验证接口（controller 仅有 parents、students、entitlement 端点）。应为「部分完成：凭证组件已合并，登录流程未接入」 |
| 5 | 物理「第三至五章概念关：在审」 | #297 已关闭未合并；#296、#298 与 0024 冲突，应标注「在审（与 0024 冲突，待裁定）」 |
| 6 | 物理「第二章应用关：在审（#290）」 | PR #290 为空（0 文件变更），应标注「空 PR」 |
| 7 | 化学「3★ 复习：有」 | 间隔配置为 null，功能未启用 |
| 8 | 数学、物理闯关、化学学习进度等「有」 | 进度只在内存中，未见持久化代码，盘点应注明「未持久化」 |

另：盘点中「英语 解锁下一单元首关 在审 #254」「数学 等级解锁 在审 #284」「语文 举一反三 在审 #292」「物理 灯灯引导 有 #271」已合并，状态应更新为「已合并」。

## 四、需总监裁定的事项

1. 物理 #296、#298 是否按 0024 不合并（建议不合并，要求数据化）。
2. 物理 #290 空 PR 是否关闭。
3. 化学 #301 新增 Dart 内容文件是否与 0024 冲突（需裁定为「第一单元既有范围内的例外」或要求数据化）。
4. 物理第一章应用关是否定稿并排期（若需要，须先在 docs/product/physics.md §6.4 补条目）。
5. 英语间隔复习、每日计划是否由英语对话接入 UI（属英语学科内工作，但盘点需更正状态）。
6. 共通登录流程（凭证校验接口）的排期（属共通对话范围）。

## 五、未覆盖范围

- 未运行 flutter test、flutter analyze、Spring Boot 测试，完成度为静态判断。
- 「框架玩法」「框架第二批」等盘点中标记为「部分」「未做」的行不在本次核对范围内，仅在相关行中顺带确认。
- 各学科数据内容（题目准确性、教材对齐）不在本次核对范围内。
