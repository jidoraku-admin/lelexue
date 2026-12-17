# PH-IN-20 核查报告：apps/physics 写死课本内容的地方（2026-12-17）

- 依据：决定 0082 第 9～12 条（真人 2026-12-17：以后还要开发其他出版社版本，只换数据就能换版本、换册）；WBS 行 PH-IN-20。
- 范围：`apps/physics` 的 lib、test、tool、assets、mastery-rules、pubspec。本行只核查，不改代码；修复行由总监另排。
- 契约说明：共通 S-54-a（`docs/architecture/shared/textbook-edition-contract.md`）核查时尚未合并。本报告按 0082 的组织方式「版本→册→单元→课」和路径约定 `assets/<版本>/<册>/…` 给出数据化方案。契约合并后，路径与文件名以契约为准，由审核行 PH-RV-113 对照复核。
- 现状：物理只有一个版本一册（人教版八年级上册，6 章 / 25 节）。资源在 `assets/data/`、`assets/learn/`、`assets/art/story/`、`assets/voice/`，没有「版本」「册」这一层。
- 方法：用 grep 找「人教、八年级、上册、第N章、第N节、chNN、课名」等字符串，再读关键文件确认。下文数字是 grep 命中数，用来估改动量，不是精确的改动点数。tool/ 目录只扫了关键词，没有逐文件深读。

## 总体结论
1. 内容数据（题库、学习关、观测题）基本已在 JSON，换内容主要是换文件。这部分合格。
2. 目录结构、章课名、章数、章与课的路由、故事挂接、掌握度条目 id 写在 Dart 代码里。换版本或换册要改约 17 个核心文件，章页面约 80 个文件要逐个去章号。这是主要问题。
3. 数据路径、进度键、掌握度 id 只有章号（`ch01`～`ch06`），没有版本与册。换册会与现有进度键冲突，需加前缀并迁移旧进度。
4. 测试里写死的数据多：约 460 处 `chNN` / `第N章` 引用，约 57 个测试文件直接读 `assets/data|learn`。

## 核查清单

| # | 位置 | 写死的内容 | 应抽成的数据 | 改动量 |
|---|------|-----------|-------------|--------|
| 1 | `lib/core/lessons.dart` `physicsLessons` | 6 章 25 节的课名（课本目录标题） | `assets/<版本>/<册>/catalog.json`：单元（章）→ 课，含 id、标题、类型（含「跨学科实践」） | 中：改为从目录读；`lessonTitle` 的「第 N 节」格式放界面文案 |
| 2 | `lessons.dart` `dataLevelLesson`、`lessonExtra`、`sliceLesson` | 关卡 id → 所在课的三张映射表（13 + 4 + 4 项） | 并入目录：每课列出自己的关卡 id 与额外入口 | 中：三表合一 |
| 3 | `lib/core/chapter_progress.dart` `physicsChapterCount = 6` | 章数写死；第一章始终开放，Boss 通过后解锁下一章 | 章数取目录单元数；解锁规则取目录或学科配置 | 小～中：9 处引用 `physicsChapterCount`、`physicsLessons` |
| 4 | `chapter_progress.dart`、`lessons.dart` 的 `lessonKey`、`lessonStepKey` | 进度键 `chNN-lM:步骤`，无版本、册 | 键加版本与册前缀；旧键按「人教版八年级上册」迁移，不丢进度 | 中：涉及持久化迁移与测试 |
| 5 | `lib/entry.dart` 第 244–249 行 | 6 条章名（`第一章 机械运动` 等） | 目录的单元标题 | 小 |
| 6 | `entry.dart` 第 415–420 行 | 6 条章 Boss 标题 | 目录单元的 Boss 标题字段 | 小 |
| 7 | `entry.dart` 第 424–452 行 | 章号 1～6 → `Ch01Loader`、`Ch02BossLoader` 等的 `switch`；每章一套 `chNN_boss_logic/page` 与 `data/chNN_boss_questions` | 目录写 Boss 题库文件，用统一加载器与通用页面；Boss 通过线、出题数放题库元数据 | 大：6×3 个结构相似的文件应合并 |
| 8 | `entry.dart` 第 527–600 行等 | 按章号 `case 1..5` 写死每章的入口、观测页、工坊页；入口文案含「第一章 观测：…」 | 目录每课列出活动类型与页面 id，由注册表创建页面；文案取目录 | 大：entry.dart 共 897 行，约一半按章写死 |
| 9 | `entry.dart` 第 321–329 行 | 关卡 id → 故事动画（`ch02-sound-concept` → `echoStory[0]` 等） | 目录每课列故事 id 与分镜数据文件 | 中 |
| 10 | `entry.dart` 第 73 行 | 注释与逻辑：「物理当前只覆盖初中（八年级上册）」，`stage` 不改变内容 | 入口接收 hub 传来的版本与册（S-54-a），缺省人教版当前册，入口签名保持兼容 | 小 |
| 11 | `lib/data/level_repository.dart` `indexAsset` | 固定读 `assets/data/levels.json` | 路径由版本与册拼出 | 小 |
| 12 | `assets/data/levels.json` 的 `entryLabel` | 入口文案含章名（13 项，如「第二章 概念关：…」） | 章名由目录提供，这里只写关卡名 | 小 |
| 13 | `lib/learn/learn_data.dart`、`assets/learn/chNN.json` | 学习关按章一个文件，路径按 `chNN` 拼 | `assets/<版本>/<册>/learn/<单元>.json`，路径由目录给出 | 小 |
| 14 | `lib/data/question_bank.dart`、`data/ch01_questions.dart`、`first_slice_questions.dart`、`p2_speed_questions.dart`、`p3_uniform_questions.dart`、`p4_frame_questions.dart`、`ch03_temperature_questions.dart`、`ch03_sublimation_questions.dart`、`ch05_lens_concept_questions.dart` | 题库加载按章或按关写死路径；文件头注释写「教材依据：人教版八年级上册第一章第 N 节 p.32」 | 加载器接收路径，路径由目录给出；教材依据写入题库 JSON 元数据 | 中：9 个文件。出版社与页码属于版本信息，应放数据 |
| 15 | `lib/core/readings.dart`、`speed_answer.dart`、`uniform_motion.dart` | 头注释写人教版八年级上册第一章第 N 节；逻辑是通用物理计算 | 逻辑不用改；注释去掉出版社字样或指向数据里的教材依据 | 小：3 处 |
| 16 | 第一章 `lib/ch01_*.dart`（约 9 个）、`p2_speed_page.dart`、`p3_uniform_page.dart`、`p4_frame_page.dart`、`choice_level_page.dart`、`main.dart`（标题「乐乐学 · 物理 第一章」「第一章 机械运动 · 赛道测速（P1）」） | 互动页面内写死题文、步骤与提示；类名、文件名带章号 | 互动玩法本身属内容，可留；题文、步骤、提示走 JSON，页面只保留渲染与交互；`main.dart` 标题取目录 | 大：逐个确认题文是否已在 JSON |
| 17 | 第二～六章 `lib/ch0[2-6]_*.dart`（约 40 个） | 同上：观测、工坊、Boss 页面，类名与文件名带章号 | 同上：页面按「活动类型」注册，不按章号 | 大 |
| 18 | `lib/story/*.dart`（echo、frost、garden、gem、mirror_maze、race）、`assets/art/story/ch2、ch3`、`assets/voice/ch3`、`pubspec.yaml` assets 清单 | 故事、插画、配音按章号落目录；pubspec 逐章列 | `assets/<版本>/<册>/story/…`，pubspec 列到册目录 | 中 |
| 19 | `lib/growth/growth.dart`、`concept/concept_player.dart`、`ch01_observation_sim.dart`、`effects/first_clear_effect.dart` 等 | 掌握条目与动画键写死：`physics.ch01.p2`、`physics.ch01.k1_ruler`…（约 14 处），无版本、册 | 条目 id 由目录生成并带版本与册；须与数据平台掌握度 id 约定对齐（`docs/architecture/data-platform-mastery.md`），含跨目录事项 | 中 |
| 20 | 各章 `chNN_boss_logic.dart`（6 个） | Boss 通过线、星级、出题数按章写 | 放目录或 Boss 题库元数据，逻辑只留通用算法 | 中（可与 #7 合并） |
| 21 | `test/`（约 57 个文件引用 `assets/data|learn`，约 460 处 `chNN` / `第N章`） | 断言写死章号、章名、题数、课名；`ch01_question_mapping_test` 等直接对照第一章映射 | 新增「替身册」测试（最小目录与题库，跑目录加载、进度解锁、入口生成），证明只换数据可换册；原测试改为读目录后断言，只保留对人教版八年级上册内容的校验 | 大：约一半测试要改 |

## 核对后不是问题的部分
- 题库、学习关、观测题、故事分镜台词已在 `assets/data/*.json`、`assets/learn/*.json`，换内容只换文件。
- 代码与数据中只有目录标题和自写内容，没有教材原文（0003/0012）。
- `mastery-rules/physics.json`、`lib/mastery/mastery_rules.dart`（规则只按学科，通用）、`physics_assets.dart`（资源读取与宽屏布局）无版本信息，不用改。
- `docs/ch01-*.md` 等第一章专用文档只是记录，不影响换版本。

## 建议的数据化方案（供总监排修复行）
1. **目录文件** `assets/<版本>/<册>/catalog.json`：单元 id、标题、Boss 标题与题库路径、课列表（id、标题、类型）；每课列关卡 id、额外入口、故事 id、学习关文件。取代 #1、#2、#5、#6、#9、#12、#20。
2. **路径**：全部资源按 `assets/<版本>/<册>/…` 搬迁，pubspec 列到册目录（#11、#13、#14、#18）。现有内容归入「人教版八年级上册」，入口缺省值不变，不破坏 hub 入口签名。
3. **页面注册表**：把按章号 `switch` 与每章一套 Boss、观测页的写法，改成「活动类型 → 页面」的注册表，页面内容从目录与 JSON 取（#7、#8、#16、#17）。这是最大的一块。
4. **进度与掌握度键**加版本、册前缀并迁移旧键，需与数据平台对齐（#4、#19）。
5. **测试**：先加「替身册」测试，再改原有测试（#21）。
6. 建议拆分顺序：目录与路径（小）→ 进度键迁移（中）→ Boss 通用化（大）→ 入口注册表（大）→ 各章页面去章号（大）→ 测试改造；约 5～7 条修复行，不适合一行完成。

## 总量估算
- 核心 Dart 文件约 17 个（lessons、chapter_progress、entry、main、level_repository、learn_data、question_bank、growth、concept_player、6 个故事文件、Boss 相关）；章页面约 80 个文件逐个去章号。
- 资源搬迁：`assets/data` 43 个文件、`assets/learn` 6 个，外加 art/story 与 voice。
- 测试约 57 个文件需检查，约一半要改。
