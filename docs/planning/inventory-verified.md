# 游戏功能盘点核对结果（逐条核实）

【项目总监｜全项目｜#68】

- 核对对象：docs/architecture/game-feature-inventory.md 中标记为「有」「在审」「未核实」的 35 项（原文未改动）。
- 核对依据：2026-12-03 main（39c9319）上的代码、docs/data 与 assets 数据文件，以及 GitHub PR 的状态与改动文件（gh api REST）。
- 完成度口径：
  - 完成：页面可进入，且判题或结算逻辑在主线代码中可达；
  - 部分完成：代码存在，但某一环节缺失（未接入页面、未结算、未配置、仅本地预览等）；
  - 未完成：代码不存在、PR 未合并或为空、或仅有设计。
- 本文件只做只读核对，不代表验收。验收仍按 stage:acceptance 执行。
- 本轮结论：24 项完成，8 项部分完成，3 项未完成（合计 35 项）。
- 核对基线：origin/main 42f8123（2026-12-03）。若与其他核对版本不一致，以本文件所列依据为准。

## 一、结论摘要

1. **物理第一章应用关不存在。** 代码中没有对应关卡（apps/physics/lib 只有 P1–P4、章 Boss 与 ch02 数据关）；docs/product/physics.md §6.4 没有第一章应用关条目；docs/planning/wbs-physics.md 的 PH-112-a/b/c 均为「未做、未定稿」。清单中「未核实」应改为「未完成」，并需先定稿。
2. **「有」的功能多数有判题逻辑，但有例外。** 英语、数学、语文、物理、化学的主要关卡均有判题代码（见逐项）。例外：英语补救练习只记录所选项、不比对答案，属于页面外壳。判题存在也不等于闭环（如物理 ch02 无通关门槛、化学 3★ 复习未启用）。
3. **清单中的 PR 状态多处过期。** 以下项标为「在审」，实际已合并：英语 #254、#265；数学 #284；语文 #292；化学 #301。清单中「有」的化学 E4（标注「#262 在途」）也已合并。
4. **清单中部分「在审」PR 实际已关闭或为空。** 物理 #297 已关闭未合并；#290 改动文件为 0（空 PR，wbs-physics PH-203 记为冻结）；#296、#298 与 main 冲突（mergeable_state=dirty）。
5. **与决定 0024 口径不一致的代码。** 化学第二单元内容仍为 Dart 常量（apps/chemistry/lib/content/chemistry_unit2_level*_content.dart）；物理 #296、#297、#298 的题目也以 Dart 常量写入（如 ch03_temperature_questions.dart）。0024 要求「第二单元以上改为数据加载」，物理章节是否适用该口径需总监确认。

## 二、逐项核对

### 英语（7 项）

| 功能 | 清单状态 | 核实状态 | 依据 |
|---|---|---|---|
| 练习引擎与题型（下落、配对、猜测、UNO） | 有 | 完成 | 判题：apps/english/lib/domain/falling_round.dart:56（hit）、match_game.dart:59（flip）、twenty_questions.dart:51、62（ask/guess）、word_uno.dart:93（play）；页面：ui/falling_game_page.dart 等 |
| 单元地图与关卡 | 有 | 完成 | ui/unit_map_page.dart；ui/level_page.dart:80（progress.record 记录星级） |
| 单元验收与 90% 门槛 | 有 | 完成 | domain/unit_acceptance.dart:7（acceptancePassRate = 0.9）、:52（correct×10 ≥ total×9）；ui/acceptance_page.dart 提交流程 |
| 补救练习 | 有 | **部分完成（无判题）** | ui/acceptance_page.dart:145 进入 RemediationPage；ui/remediation_page.dart 仅记录所选项（_answers，:33），全文件无正误比对，「确认完成」直接结束；属于页面外壳 |
| 间隔复习 | 有（已合并） | **部分完成** | domain/spaced_review.dart 为纯逻辑（间隔 1/3/7/15 天，:4–:10）；全仓库中仅 test/spaced_review_test.dart 引用，无页面或数据层接入 |
| 解锁下一单元首关 | 在审 #254 | 完成（清单状态过期） | #254 已合并；domain/progress.dart:91、:236；ui/unit_map_page.dart:106–122；ui/unit_list_page.dart:33 |
| Unit 2、3 知识点清单与验收入口 | 在审 #265（已合并）、#190 | 完成（清单状态过期） | #265 已合并；apps/english/assets/data/unit2.json、unit3.json 存在；内容未逐条核对 |

### 数学（3 项）

| 功能 | 清单状态 | 核实状态 | 依据 |
|---|---|---|---|
| 第一单元游戏（unit01） | 有 | 完成 | apps/math/lib/unit01/judge.dart:31（judgeChoice）；unit01_page.dart:34；题目 docs/data/math-g3-unit01-items.json 共 6 题。注：题量为 6 题，仅覆盖第一单元首批 |
| 等级解锁与第 2 岛入口 | 在审 #284 | 完成（清单状态过期） | #284 已合并；apps/math/lib/unlock/island_unlock.dart（IslandUnlockTable 默认 {1:1, 2:2}，注释称为占位值）；entry.dart:54–58、:123–125 接入入口；test/island_unlock_test.dart 存在。注：代码中的门槛仍为占位值，是否与总监定稿一致未核实 |
| 向导 | 有 | 完成 | unit01/judge.dart 的 Unit01Item.hint 字段；6 题均有 hint（docs/data/math-g3-unit01-items.json）；unit01_page.dart:41 作答错误时显示提示或兜底文案 |

### 语文（5 项）

| 功能 | 清单状态 | 核实状态 | 依据 |
|---|---|---|---|
| 字与拼音配对 | 有 | 完成 | apps/chinese/lib/domain/match_session.dart:47–79（tap 判定 correct/wrong）；ui/match_page.dart:_tap |
| 偏旁选字 | 有 | 完成 | domain/radical_pick_session.dart:78–97（pick 判定） |
| 句中选词填空 | 有 | 完成 | domain/sentence_fill_session.dart:94–104 |
| 阅读选择题 | 有 | 完成 | domain/reading_session.dart:87–89（answerIndex 判定） |
| 举一反三选词迁移 | 在审 #292 | 完成（清单状态过期） | #292 已合并；apps/chinese/assets/data/chinese-unit1.json 的 stepTransfer 含 6 题；domain/chinese_unit1_adapter.dart:84；entry.dart:135–144 入口 |

### 物理（9 项）

| 功能 | 清单状态 | 核实状态 | 依据 |
|---|---|---|---|
| 第一章 P1 刻度尺读数（首关） | 有 | 完成 | apps/physics/lib/first_slice_questions.dart:34–41（judgeQuestion）；main.dart:46–60（_submit）。注：清单写的 first_slice、main 均存在 |
| 第一章 P2–P4 | 有 | 完成 | p2_speed_page.dart:33 与 core/speed_answer.dart:66（judgeSpeedAnswer）；p3_uniform_questions.dart:26–28；p4_frame_questions.dart:17；p2–p4 页面以 passesSliceLevel 判定通关（如 p2_speed_page.dart:119） |
| 第一章章 Boss 与补救 | 有 | 完成 | apps/physics/lib/ch01_boss_logic.dart（bossMaxHp = 8，bossPassDamage = 6）；ch01_boss_page.dart:38（挑战作答）、:72（补救作答）；题目 ch01_boss_questions.dart |
| 第一章徽章预览、闯关顺序 | 有 | **部分完成** | 闯关顺序：core/slice_progress.dart:19–23（isUnlocked，P1 起依次解锁）完成。徽章：slice_progress.dart:27（badgeEarned）与 entry.dart:115–116 仅为本地预览，文案为「本地预览，尚未上报」；slice_progress.dart 文件头注释写明不发布掌握度事件 |
| 灯灯引导 | 有 #271 | 完成 | #271 已合并；灯灯台词见 main.dart 与 p2–p4、first_slice_questions.dart 等。注：仅为文字台词，动画另计，清单「动画故事」为未做 |
| 第一章应用关 | 未核实 | **未完成（不存在）** | 代码：apps/physics/lib/entry.dart 仅登记 P1–P4、章 Boss 与 assets/data/levels.json 中的数据关（仅 ch02）；无第一章应用关文件。设计：docs/product/physics.md §6.4 无第一章应用关条目；docs/planning/wbs-physics.md PH-112-a/b/c 均为「未做；未定稿」。需先定稿，再开发 |
| 第二章概念关 | 有 | **部分完成** | 实际为数据驱动通用页：apps/physics/lib/choice_level_page.dart 与 assets/data/ch02-sound-concept.json（清单写的 ch02_sound_concept_page 文件不存在，应修正）。判题：apps/physics/lib/data/choice_level.dart（ChoiceQuestion.judge）与 choice_level_page.dart:54。缺口：结束页仅显示「答对 x / y」（choice_level_page.dart 结尾），无通关门槛、无掌握度结算 |
| 第三至五章概念关 | 在审 #296、#297、#298 | **未完成** | #296 与 #298 为 open 且 mergeable_state=dirty（与 main 冲突）；#297 已于 2026-12-02 关闭未合并；main 上无第三至五章文件。三个分支的页面均含判题（judge），但题目以 Dart 常量写入（如 ch03_temperature_questions.dart），与 0024 口径不一致 |
| 第二章应用关 | 在审 #290 | **未完成（冻结）** | #290 为 open，改动文件数为 0（空 PR）；docs/planning/wbs-physics.md PH-203 记为「冻结；改动已于 b283621 清空；总监裁定保持开放不推进；需以数据形式重提」 |

### 化学（8 项）

| 功能 | 清单状态 | 核实状态 | 依据 |
|---|---|---|---|
| 第一单元下落选择 | 有 | 完成 | apps/chemistry/lib/slices/u1_drop_select/u1_drop_select_page.dart:40–44（isCorrect + scoring.recordAnswer） |
| 第一单元仪器配对 | 在审 #301 | 完成（清单状态过期） | #301 已合并；slices/u1_match/u1_match_page.dart:56–57（判定与记录） |
| 第一、二单元 2★/3★ 内容 | 有 | **部分完成** | 判题可用（content/question.dart:30 isCorrect）；但题目以 Dart 常量写入（content/chemistry_unit1_level2/3_content.dart、chemistry_unit2_level2/3_content.dart），与 0024 口径不一致（清单已标注「0009 违规，见 0024」，仍未修正） |
| E1 收集方法选择 | 有 | 完成 | slices/e1_collect_method/e1_page.dart → QuizPage；slices/quiz_page.dart:48–59（判定与记分）；content/chemistry_content.dart:10（e1Questions） |
| E2 过氧化氢制氧 | 有 | **部分完成** | 判题完成（QuizPage，同上）；拖拽搭建未实现（e2_page.dart 文件头注释写明「共通框架第二批上线后改为拖拽」；全代码无 Draggable/DragTarget） |
| E3 带火星木条检验 | 有 | 完成 | slices/e3_oxygen_test/e3_page.dart → QuizPage；content/chemistry_content.dart:82（e3Questions） |
| E4 木炭、铁丝燃烧 | 有（#262 在途） | 完成（清单状态过期） | #262 已合并；slices/e4_charcoal_iron/e4_page.dart → QuizPage；content/chemistry_content.dart:115（e4Questions） |
| 学习进度页、向导台词、3★ 复习 | 有 #282、#280、#291 | **部分完成** | #282、#280 已合并。进度页：slices/progress_page.dart。向导台词：content/chemistry_guide.dart。**3★ 复习未启用**：apps/chemistry/lib/config.dart:3 为 `chemistryReviewInterval = null`，注释写明「未配置时 3★ 不启用」，entry.dart:51 据此注入；代码已就绪，配置未下发。进度与掌握度仅存于页面状态，见「跨学科观察」 |

### 共通（3 项）

| 功能 | 清单状态 | 核实状态 | 依据 |
|---|---|---|---|
| 家长登录设计 | 有 #253 | 完成（仅设计） | #253 已合并；docs/architecture/shared/identity.md §9（家长登录设计，草案，未启用）；0019 决定 |
| 学生登录草案、短信桩 | 有（未启用） #229、#240 | **部分完成** | 草案：docs/architecture/shared/identity.md §8；packages/shared/lib/identity/identity_service.dart 为内存实现，无网络调用，apps 中未引用；短信桩：services/identity/src/main/java/jidoraku/lelexue/identity/SmsSender.java 与 LocalLogSmsSender.java（#240 已合并）。IdentityController 仅暴露 parents、students、seats、entitlement 接口，未见学生登录接口 |
| hub 登记 | 有 #211、#239 | 完成 | #239 已合并（替代已关闭的 #211）；apps/hub/lib/registry.dart:34–60 登记英语、数学、语文、物理、化学五个学科入口 |

## 三、跨学科观察（清单之外，供总监参考）

1. **「未做」项中有代码痕迹，清单需更新：**
   - 英语「每日学习计划」：#321 已合并；apps/english/lib/domain/daily_plan.dart 与 data/daily_plan_store.dart 存在，并有 test/daily_plan_test.dart；apps/english/lib/ui 中无引用，属于数据层已有、未接入页面。
   - 英语「埋点」：#320 已合并；apps/english/lib/data/analytics_recorder.dart 已被 acceptance、level、remediation、unit_list 四个页面引用；事件上报端未核实。
   - 共通「家长与学生登录开发」「账号」：services/identity 已有账号创建、席位与权益接口（IdentityService.java）；#322 已合并口令哈希与失败锁定（PasswordHasher、LoginLockout），但二者目前未被 IdentityService 或 IdentityController 调用，登录接口未暴露。
2. **进度与掌握度不持久。** 仅英语使用本地存储（progress_store.dart、daily_plan_store.dart，依赖 shared_preferences）。数学、语文、物理、化学的进度与掌握度只存于页面状态，退出即丢。化学「学习进度页」依赖的也是这份内存状态。
3. **清单中的 PR 与分支名需要定期核对。** 例如化学 E4 标注「在途」，实际已合并。

## 四、需总监决定的事项

1. 物理第一章应用关：清单「未核实」改为「未完成」，并决定是否先走设计定稿（physics.md §6.4 补条目，PH-112-a）。
2. #290（物理第二章应用关，空 PR）：是否关闭（当前为冻结、保持开放）。
3. #296、#298（物理第三、五章概念关，冲突）：是否要求以数据形式（0024）重提，还是按 Dart 常量合并。
4. 化学第二单元及 2★/3★ 内容仍为 Dart 常量：0024 的整改时限。
5. 化学 3★ 复习的间隔配置：何时由后台下发。
6. 数学岛屿解锁门槛仍为占位值：是否与 #284 定稿的门槛一致。

## 五、未核实范围

- 未运行 flutter test、dart analyze 或 Java 测试；所有结论基于代码阅读与文件存在性。
- 未逐条核对题目内容（题干、选项与答案的正确性）。
- 清单中标记为「未做」「部分」的框架项（Flame、Rive、Lottie、拖拽搭建等）不在本轮范围内。
