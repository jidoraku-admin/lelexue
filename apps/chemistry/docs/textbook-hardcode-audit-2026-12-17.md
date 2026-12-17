# C-IN-17 化学：写死课本内容、版本、册别、单元的核查报告（2026-12-17）

依据：决定 0082 第 9～12 条（真人 2026-12-17：以后还要开发其他出版社版本，只换数据就能换版本、换册）。
对照：共通 S-54-a 契约（`docs/architecture/shared/textbook-edition-contract.md`，截至本报告尚未发布）。契约未出时，按 0082 第 9 条口径核查：版本→册→单元→课；目录、知识点、题目、讲解、动画脚本、音频与插画清单全部放数据文件，路径 `assets/<版本>/<册>/…`。契约发布后如口径有差异，以契约为准，由总监另排修复行时复核本表。
范围：`apps/chemistry/lib`、`assets`、`test`。本行只核查，不改代码。

## 总体结论
- 已数据化（可保留）：题目（`assets/data/*_questions.json`）、实验/搭建/排序、学习讲解（`assets/learn/unitNN.json`）、单元清单 `chemistry_units.json`。
- 未数据化，或没有「版本/册」这一层：资源路径平铺为 `assets/data/`、`assets/learn/`，文件名带单元号；知识点 id 前缀 `chemistry.g9.v1.` 写在 Dart 里多处；课表、进度页知识点表、单元动画脚本、配方玩法、向导台词等课本内容是 Dart 常量；入口按课号、单元号写分支。
- 换版本要改代码的地方共 14 项（H-1～H-14），其中 H-1、H-4、H-8 为大改动量。

## 清单

| 编号 | 位置 | 写死了什么 | 应抽成 | 改动量 |
|---|---|---|---|---|
| H-1 | `lib/content/lessons.dart`（`chemistryLessons`，约 48 课，id 形如 `u03.l2`，课名如「课题1 物质的变化和性质」，知识点与玩法引用） | 整册课表、课名、课—知识点—玩法的对应 | `assets/<版本>/<册>/lessons.json`；代码只读，`lessonsOfUnit`/`ownsPoint` 改读数据 | 大（约 260 行常量迁出） |
| H-2 | `lib/slices/progress_page.dart:130-`（`chemistryKnowledgePoints`，含「第一单元 走进化学世界」等单元名与知识点名） | 进度页单元名与知识点表 | 由 H-1 课表与 `chemistry_units.json` 派生；知识点名入 `knowledge_points.json` | 中 |
| H-3 | `lib/entry.dart:479`、`lib/learn/learn_data.dart:50`、`lib/entry.dart:912`、`lib/entry.dart:985-1003` | id 前缀 `chemistry.g9.v1.` 写在字符串替换与常量里；`_u1DropPoint`、`_unit2Level2Entries` 写死 u01.k001、u02.k001～k004（3★ 已清单化，2★ 仍写死） | 由入口传入的「版本/册」上下文拼前缀；2★ 入口并入 `chemistry_units.json` | 中 |
| H-4 | `lib/entry.dart` 约 575-760：`n == 1 && lesson.id == 'u01.l1'` 等按课号、单元号挂载专用玩法（下落选择、仪器配对、烧杯安全、第二单元 E1/E3 等）；`:358`「第一单元题目加载失败」文案 | 玩法入口按课号写死；文案含单元名 | 课表数据里写 `plays: [{kind, dataRef}]`，入口按 kind 派发；文案取单元标题数据 | 大 |
| H-5 | `lib/entry.dart:940-960`（`_loadPlay`：`2/3/4/6/7` 手写映射到 `loadUnitNExperiments`） | 单元号→加载函数 | 清单每个单元列出 experiments/builds/sorts 文件，统一 `loadUnitPlay(unit)` | 中 |
| H-6 | `lib/content/unit{2,3,4,6,7}_experiment_loader.dart`、`build_loader.dart:7-10,159-171`、`sort_loader.dart:7-8,131`、`e1/e3/lesson_question_loader.dart`、`chemistry_unit1_drop_content.dart:19`、`chemistry_unit1_drop_level2_content.dart:11`、`chemistry_unit1_match_content.dart:12`、`unit1_question_loader.dart:11,135` | 数据文件路径写死（含单元号、`unit4_5` 合并文件），无版本/册目录 | 路径 = 「版本/册」前缀 + 清单字段；约 17 个路径常量归并 | 中（多文件，机械） |
| H-7 | `lib/learn/learn_data.dart:123` | `assets/learn/unit${NN}.json`，无版本/册层 | `assets/<版本>/<册>/learn/unitNN.json` 或清单字段 | 小 |
| H-8 | `lib/slices/unit_animation/unit_animation.dart`：`u2OxygenSpec`～`u7CombustionSpec` 六个 `UnitAnimationSpec`（分镜台词、秒数、安全提示、动画键 `uN_01`） | 单元动画脚本是 Dart 常量 | `assets/<版本>/<册>/animations/uN_01.json`，入口按清单取（台词仍须原创，0003/0012） | 大（约 120 行台词迁出） |
| H-9 | `lib/content/recipe_data.dart`（u01.l1、u01.l2 两课的配方步骤、提示、错因） | 配方玩法内容 | `assets/<版本>/<册>/recipes.json` | 中 |
| H-10 | `lib/content/chemistry_content.dart`（E1～E4 题目，知识点 u02.k001～k004）、`chemistry_unit2_level2_content.dart`（安全提示）；`slices/e2_h2o2_oxygen/e2_page.dart:12`、`e4_page.dart` 引用 | 第二单元题目与安全提示仍有 Dart 常量（多数已迁 JSON） | 并入 `chemistry_unit2_questions.json`，删除旧常量；`unit2SetE2` 等题组号入清单 | 中 |
| H-11 | `lib/content/chemistry_guide.dart`（烧杯、氧博士台词，「第二单元负责人」）；`entry.dart:717-718` | 向导台词与单元绑定 | `guides.json`（角色、所属单元、开场/通关语） | 小 |
| H-12 | `lib/content/unit1_question_loader.dart:15-30`（题组号 `U1A/U1B/U1A-L2…`、`unit2SetL2`、`unit2Level3Sets`）；`entry.dart:959`「复习题只从第一单元题库取」；`unit_gate.dart:8,52`「第一单元始终开放」 | 复习题池与解锁规则假设「第一单元」；题组号在代码里 | 复习池与首单元由清单标记；题组号只存在于数据（须保持 0035 第 7 条行为） | 中 |
| H-13 | `lib/scoring/chemistry_scoring.dart:288-299`（id 正则 `^chemistry\.g\d+\.v\d+\.u\d+\.k\d{3}$`） | 已允许任意年级/册，但 id 中没有出版社版本 | 与 S-54-a 对齐：id 是否带版本码由契约决定；本行不改，列为待契约决定项 | 小（视契约） |
| H-14 | 动画/插画资源键：`unit_animation.dart:31`（`chemistry.$animKey`）、`u1_*` 各动画的 `AnimationKey('chemistry.c1.…')` | 资源键不含版本与册，换版本时素材会冲突 | 键加版本/册前缀，随 S-54-a 路径约定 | 小到中 |

## 测试里写死的数据
- 约 52 个测试文件、约 120 处引用 `g9`、`unitNN`、「第一/二单元」或具体课名。典型：`unit_manifest_test.dart`、`lesson_entry_test.dart`、`learn_unit01_data_test.dart`、`learn_units_2_7_data_test.dart`、`unit1_fixture.dart`、`unit_progression_playtest_test.dart`、`progress_page_test.dart`、`platform_sync_test.dart`。
- 处理建议：
  1. 保留一组「现册（人教版九年级上册）数据完整性」测试，期望值从数据文件读，不手抄；
  2. 增加一条契约测试：用一份最小的假版本数据（1 单元 1 课）启动入口，能列出单元与课、能进入学习，证明只换数据即可换版本；
  3. `unit1_fixture.dart`、`chemistry_content.dart` 的内联题目改为读 fixture JSON。
- 改动量：中（约 15 个文件需改期望值来源，其余只涉及 id 前缀常量）。

## 其他
- 已有的好基础：`chemistry_units.json` 已支持「新增单元只加清单与题目文件」（C2-00）；`learn/unitNN.json` 文件头已写 source 与 authored_by（0048）。可作为化学侧对接 S-54-a 的起点。
- 目前只有一册（人教版九年级上册，`g9.v1`）。`pubspec.yaml` 现为整个目录声明 `assets/data/`、`assets/learn/`，改成 `assets/<版本>/<册>/` 需新增声明，计入 H-6、H-7。
- 产品代码里没有出版社名称字符串（`lib` 中无「人教」），缺的是数据层与入口参数，不是显示文字。

## 建议修复排序（供总监另排，本行不排期）
1. S-54-a 发布后，先做 H-13、H-14、H-6、H-7（路径与 id 约定，机械改动）。
2. 再做 H-1、H-2、H-3、H-5（课表与进度页数据化，大头）。
3. 然后 H-4、H-8、H-9、H-10、H-11、H-12，最后做测试改造（契约测试 + 假版本数据）。
估计 6～8 个修复行，其中 H-1、H-4、H-8 各占一行。
