# PH-IN-20 物理写死课本内容核查报告（2026-12-17）

依据：决定 0082 第 9～12 条。本行只核查，不改代码。共通契约 S-54-a（`docs/architecture/shared/textbook-edition-contract.md`）尚未落地，本报告按决定 0082 第 9 条的「版本→册→单元→课」与「路径 assets/<版本>/<册>/…」口径列清单；契约发布后由总监核对差异。

结论：物理现状为「人教版八年级上册」单版本单册，以章号（1–6）为键硬编码。要换版本或册，下面各项都要动。改动量：S 约半天以内，M 约 1 天，L 数天。

## 清单

| # | 位置 | 写死内容 | 应抽成的数据文件 | 改动量 |
|---|---|---|---|---|
| 1 | `lib/core/lessons.dart` `physicsLessons` | 6 章、每章课名列表（目录标题） | `assets/<版本>/<册>/catalog.json`（单元→课，含 id、名称） | M |
| 2 | `lib/core/lessons.dart` `dataLevelLesson`、`lessonExtra`、`sliceLesson` | 关卡 id→课序号映射，按「第几节」写死 | 同上 catalog 的课条目里挂 `levels: [...]` | M |
| 3 | `lib/core/lessons.dart` `lessonKey`/`lessonStepKey` | 进度键 `chNN-lM`，不含版本、册 | 键加前缀 `<版本>/<册>/`，并写旧键迁移（保进度） | M |
| 4 | `lib/core/chapter_progress.dart` `physicsChapterCount = 6` | 章数；`isChapterUnlocked` 以章号 `chapter-1` 判定；Boss 集合按章号 | 章数与解锁顺序读 catalog；Boss 键带册 | M |
| 5 | `lib/entry.dart` `_chapterNames`（约 244 行）、Boss 标题 switch（约 415–420 行） | 「第一章 机械运动」等章名与 Boss 标题 | catalog 的单元名、`bossTitle` | S |
| 6 | `lib/entry.dart` 约 487–600 行关卡表 | 每章每课的入口、标题、页面类，如 `go(2,'第二章 观测：声音的音调',…)` 按章号分支 | catalog 课条目声明「关卡类型+数据文件」，代码按类型（观测、概念、工坊、Boss）通用渲染；页面类保留 | L |
| 7 | `lib/entry.dart` 约 321–329 行 | 关卡 id→故事分镜（`echoStory[0]` 等）的 switch | 故事清单 `story-index.json`（关卡 id→故事 id） | S |
| 8 | `assets/data/levels.json` 及 `ch0N-*.json` 文件名；`entry.dart` 多处直接写 `assets/data/ch04-…json` | 关卡 `entryLabel` 含「第一章」，文件名带章号、扁平存放，路径在代码里拼 | 按 `assets/<版本>/<册>/…` 存放，路径由 catalog 给出 | L |
| 9 | `lib/review/review_session.dart`、`review_loader.dart` | `ch01..ch06ReviewAsset` 常量、`ch0NKnowledgePointNames` 六张知识点名称表、`reviewChapters`（含「第N章 复习」） | 知识点名称并入各 `ch0N-review.json`；章列表读 catalog | M |
| 10 | `lib/data/ch0N_boss_questions.dart`、`ch01_questions.dart`、`p2_speed_questions.dart`、`p3_uniform_questions.dart`、`p4_frame_questions.dart`、`ch03_temperature_questions.dart`、`ch03_sublimation_questions.dart`、`ch05_lens_concept_questions.dart`、`first_slice_questions.dart` | 题目与选项直接写在 Dart 常量里（约 14 个文件） | 题库 JSON（已有 `question_bank.dart` 加载器，题目模型遵循决定 0022），移入 `assets/<版本>/<册>/questions/` | L |
| 11 | `lib/story/*_story.dart`（race、echo、frost、gem、mirror_maze、garden）与 `story_chain.dart` 的 `physics.chNN.story_*` 键；`pubspec.yaml` 只登记 `art/story/ch2/`、`ch3/`、`voice/ch3/` | 故事分镜、台词写在 Dart；动画键含章号；资源按章目录登记 | 故事脚本 JSON + 资源清单 `assets/<版本>/<册>/story/`；pubspec 登记册级目录 | L |
| 12 | `lib/learn/learn_page.dart`、`learn_sim.dart`、`assets/learn/ch01–04.json` | 学习数据只有 ch01–04 且按章命名；嵌入模拟 id、路径写死 `ch01_observation` | 学习讲解入 catalog 课条目；模拟 id→数据文件映射入数据 | M |
| 13 | `lib/main.dart`（标题「物理 第一章」「赛道测速（P1）」）、`entry.dart:73` 注释「八年级上册」、`growth/growth.dart:171` 的 `physics.ch01.p2` 等知识点 id | 展示文案与知识点 id 带章号 | 文案读 catalog；知识点 id 加版本前缀并出映射表（保已有掌握记录） | M |
| 14 | `tool/gen_ch2_voice.py`、`gen_ch3_voice.py`、`physics-ch2/3-voice.yml` | 配音脚本按章号分文件，输出路径带 `ch2/ch3` | 合并为一个脚本，参数传版本、册、单元 | S |
| 15 | `test/`（约 96 个文件含章号或课本内容） | 测试断言具体章名、课数、第 N 节标题，`ch01_fixture` 等；换册会批量失败 | 改为读 catalog 断言结构；另加「换一份小 catalog 能跑通导航与解锁」的契约测试 | L |
| 16 | 代码注释「教材依据：人教版八年级上册…」（约 12 个文件） | 仅注释，不影响运行 | 随题库 JSON 迁移改为数据里的 `source` 字段 | S |

## 不需改的部分
- `assets/data/ch0N-*.json` 的内容本身已是 JSON，只需移动路径并补 catalog（第 8 项）。
- `mastery-rules/physics.json` 的规则（等级、阈值）不含课本内容。
- `assets/audio/sfx_*.wav` 为通用音效。
- 解锁玩法「通过本章 Boss 开下一章」可保留，但章序须读 catalog（第 4 项）。

## 建议修复顺序（供总监另排）
1. 先做第 1–5 项与第 8 项（catalog + 路径），是其余各项的前提。
2. 再做第 9、10、11、12 项（内容数据化），可按章并行。
3. 第 3、13 项涉及已有用户进度与掌握记录，须带迁移与回归测试，单独一行。
4. 第 15 项测试随各项同步改，不要最后一起改。

## 补充条目（并入自 PR #3501 的增量，2026-12-17）
以下为上表未单列的项，编号接续：

| # | 位置 | 写死内容 | 应抽成的数据文件 | 改动量 |
|---|---|---|---|---|
| 17 | `lib/entry.dart:284` `int.parse(entry.id.substring(2, 4))`、`:491` 的 `'ch0$ch-'` 前缀过滤 | 从关卡 id 前缀 `chNN` 解析章号，只支持两位数章号、一位数前缀 | 关卡数据带 `unit`、`lesson` 字段，代码不再解析 id | S |
| 18 | `entry.dart` 的 widget key（`chapter-$ch`、`entry-ch01-*`）、`tool/`、`mastery-rules/` | 章号嵌入 key 与规则文件名 | 随第 17 项改为 catalog id；确认 mastery-rules 是否按版本分文件 | S |
| 19 | `assets/data/*.json` 中含「人教／上册」字样的题干与讲解（chNN-boss、review 等约 20 个文件、约 200 处） | 题目文字引用版本、页码 | 逐条判断：教材引用改为不含版本的表述或放入 `source`；学科内容保持。此次未逐条审阅 | M（需人工核对） |
| 20 | 知识点 id 体系 `physics.chNN.*`（与第 13 项相关） | id 含章号，章号随版本变化 | id 与版本无关（如 `physics.motion.average-speed`），catalog 负责映射各版本章课；需同步 `docs/architecture/data-platform-mastery.md` 并迁移已上报进度 | L，中/大事，建议总监单独决定 |

补充说明：
- 第 6、8、10 项中，`assets/` 引用约 65 处、分布 34 个文件；`ch0X_*.dart` 玩法文件共 49 个按章命名（如 `Ch05WorkshopTelescopePage`），重命名优先级低于第 6、8、10 项。
- 第 15 项：测试中 87 个文件引用 `chNN`（约 358 处）。
- 顺序补充：第 20 项与第 3、13 项同属进度迁移，合并为一行；第 19、18 项可延后。
- 未覆盖：第 19 项未逐条审阅 JSON 题干文字；android/ios/web 平台壳无课本内容，未审查。

## 换版本验收口径（建议）
准备一份最小第二版本 catalog（两单元各两课）放进 fixture，仅替换数据文件：能显示单元与课、能进入课、Boss 解锁顺序正确、旧进度不丢；代码中不再出现章名、课名字符串与 `chNN` 路径。

## 补充（并入 PR #3512 的增量条目，2026-12-17；编号顺延 21 起）
以下为另一份核查中本报告未覆盖的条目；其余条目与上表重复，不再列出。

| # | 位置 | 写死内容 | 应抽成的数据 | 改动量 |
|---|---|---|---|---|
| 21 | 各章 `chNN_boss_logic.dart`（6 个） | Boss 通过线、星级、出题数按章写 | 放 catalog 或 Boss 题库元数据，逻辑只留通用算法（可与第 6 项合并） | M |
| 22 | `lib/core/readings.dart`、`speed_answer.dart`、`uniform_motion.dart` | 头注释写「人教版八年级上册第一章第 N 节」；逻辑为通用物理计算 | 逻辑不改，注释去出版社字样（并入第 16 项） | S |
| 23 | 掌握条目 id（`physics.ch01.p2`、`physics.ch01.k1_ruler` 等约 14 处） | 无版本、册 | id 由 catalog 生成；须与 `docs/architecture/data-platform-mastery.md` 的掌握度 id 约定对齐（含跨目录事项，并入第 13 项时一起协调） | M |
| 24 | `lib/data/level_repository.dart` `indexAsset` | 固定读 `assets/data/levels.json` | 路径由版本与册拼出，入口缺省值保持人教版当前册，不破坏 hub 入口签名 | S |

估算补充：核心 Dart 文件约 17 个，章页面约 80 个文件需逐个去章号；`assets/data` 43 个文件、`assets/learn` 6 个需搬迁；测试约 57 个文件直接读 `assets/data|learn`。
