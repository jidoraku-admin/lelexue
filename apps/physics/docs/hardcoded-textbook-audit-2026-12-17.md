# 物理写死课本内容核查报告（PH-IN-20，2026-12-17）

依据：决定 0082 第 9～12 条（真人要求：换版本、换册只换数据）。本行只核查，不改代码；修复行由总监另排。
对照：共通 S-54-a（教材版本数据层契约，截至本报告尚未出文档）。契约未出时，按「版本→册→单元→课」目录 + 数据文件的口径对照；契约出后需复核路径约定。
范围：`apps/physics` 的 lib、test、assets、tool、mastery-rules、docs。扫描关键词：人教/八年级/上册/出版社/章节号/资源路径。

## 总体结论
- 内容数据（题库、学习卡、观察、复习）已在 `assets/` JSON，但**目录结构（章、课、课名）、资源路径、关卡与课的映射、进度键、掌握点 id 全部写死在 Dart 代码里**。
- 当前没有任何「版本」「册」概念：路径是 `assets/data/chNN-*.json`，键是 `chNN-lM`，章数是常量 6。换版本（如沪科版、教科版）或换册（八年级下册）必须改代码。
- 无出版社名称的运行时写死；版本字样仅在注释和 JSON `source` 字段（见 K-1）。

## 清单

| 编号 | 位置 | 写死内容 | 应抽成 | 改动量 |
|---|---|---|---|---|
| H-1 | `lib/core/lessons.dart:5` `physicsLessons` | 6 章的全部课名（人教八上目录） | 版本目录文件 `catalog.json`：版本→册→单元→课（id、标题、类型：普通课/跨学科实践） | 中：新增加载器，`lessonTitle` 等改为读目录 |
| H-2 | `lessons.dart:19,40,47` `dataLevelLesson`、`sliceLesson`、`lessonExtra` | 关卡 id→课号映射、P1–P4 到第一章课号 | 目录文件中每课列出其关卡 id 与步骤；`lessonExtra` 并入目录 | 中 |
| H-3 | `lib/core/chapter_progress.dart:12` `physicsChapterCount = 6`；`entry.dart:353,771,780` | 章数常量 6；「章 Boss 通过解锁下一章」按 1..6 循环 | 章数取自目录单元数 | 小 |
| H-4 | `lib/entry.dart:243` `_chapterNames`、`:236` `_titles` | 6 个单元名、第一章 4 个小关名 | 目录文件中的单元名、关卡名 | 小 |
| H-5 | `entry.dart:321-329` | 按关卡 id 字符串（`ch02-sound-concept` 等）选故事 | 关卡数据里声明 `story` 字段；代码只读字段 | 小～中 |
| H-6 | `entry.dart:284`：`int.parse(entry.id.substring(2, 4))` 及 `'ch0$ch-'` 前缀过滤（:491） | 从 id 前缀 `chNN` 解析章号；仅支持两位数章、一位数前缀 | 关卡数据带 `unit`、`lesson` 字段 | 小 |
| H-7 | `entry.dart:534-590`、`:818`、`:880`；`ch0X_*_page.dart` 内 `assets/data/...` | 按章硬编码的入口 key、资源路径、实验/观察入口（约 65 处 `assets/` 引用，分布 34 个文件） | 资源路径由目录/关卡索引给出，基础目录由「版本/册」决定，如 `assets/<版本>/<册>/...` | 大：每个玩法页的资源读取改走统一解析 |
| H-8 | `lib/data/level_repository.dart:9` `assets/data/levels.json`；`lib/data/ch0X_*_questions.dart`、`ch0X_boss_logic.dart`（`ch01_questions.dart` 等） | 单一 levels.json 索引；每章一个 Dart 题库入口与 Boss 逻辑文件 | 每册一份索引；章 Boss 题与逻辑参数数据化，Dart 只保留通用 Boss 逻辑 | 大：6 个 boss_logic 与 ch0X_questions 需合并为通用实现（需先确认各章逻辑差异） |
| H-9 | `lib/review/review_loader.dart:23` `reviewChapters` | 6 章复习标题、资源常量、知识点名称表（`chNNKnowledgePointNames`） | 复习清单入目录：标题、题库文件、知识点 id→名称 | 中 |
| H-10 | `lib/growth/growth.dart:169-176` | 掌握点 id 写死 `physics.ch01.pN`、`physics.ch0$chapter.boss` | id 由目录给出（含版本无关的知识点 id，见 K-3） | 小，但涉及已上报数据的兼容 |
| H-11 | `lib/learn/learn_data.dart:108` | `assets/learn/$name.json`，`name` 即 `chNN` | 目录指定学习卡文件 | 小 |
| H-12 | `lib/ch0X_*.dart`（49 个文件名与类名带章号，如 `Ch05WorkshopTelescopePage`） | 玩法文件按章命名；玩法与章绑定 | 玩法按类型（观察、工坊、系列）命名并由数据配置参数；章号只在数据里 | 大（重命名 + 数据化），可分批；优先级低于 H-7、H-8 |
| H-13 | `lib/entry.dart:73` 注释与 `stage` 参数 | 「只覆盖初中（八年级上册）」，stage 不影响内容 | 入口接收「版本+册」参数，据此选目录 | 小，随 S-54-a 入口约定 |
| H-14 | `lib/entry.dart` 的 widget key（`chapter-$ch`、`entry-ch01-*`）和 `tool/`、`mastery-rules/` | 章号嵌入 key 与规则文件名 | 随 H-6 改为目录 id；mastery-rules 需确认是否按版本分文件 | 小 |
| T-1 | `test/`：87 个文件引用 `chNN`（约 358 处），`test/support/ch01_fixture.dart` | 测试写死章节号、课号、资源名、题目数量（如 `lesson_min_counts_test.dart`、`ch01_boss_test.dart`、`chapter_progression_playtest_test.dart`） | 数据校验类测试改为遍历目录；行为测试用小型测试目录夹具，不依赖真实课本内容 | 大：需随 H-1～H-9 一起改，建议同一修复行完成 |
| K-1 | 注释「教材依据：人教版八年级上册第N章第M节 pXX」（lib 约 10 个文件）；`assets/learn/ch01.json` 等的 `source` 字段（learn 6 个文件、data 约 30 个 JSON） | 版本、页码写在注释与 `source` 字段 | `source` 属数据，合理；换版本时随数据一并替换。注释中的页码应改为指向数据来源文档，避免换版本后失真 | 小，可延后 |
| K-2 | `assets/data/*.json` 中含「人教/上册」等字样的题干或讲解（chNN-boss/review 等约 20 个，共约 200 处） | 题目文字中引用版本、页码 | 需逐条判断：若是教材引用，换成不含版本的表述或放入 `source`；若是学科内容，保持 | 中：需人工逐条核对，此次未逐条审阅 |
| K-3 | 知识点 id 体系 `physics.chNN.*` | id 含章号，章号随版本变化 | 知识点 id 应与版本无关（如 `physics.motion.average-speed`），目录负责映射到各版本的章课；需同步数据平台掌握规则（见 `docs/architecture/data-platform-mastery.md`） | 大且涉及已上报进度迁移，需总监决定 |

## 对总监排修复行的建议
1. 先等 S-54-a 契约，然后复核本表路径与字段名。
2. 修复顺序：H-1/H-2/H-3/H-4/H-9（目录加载器，一次做）→ H-6/H-10/H-11/H-13（键与入口）→ H-7/H-8（资源路径、Boss 通用化）→ T-1 随同。H-12 与 K-1、K-2 可延后。
3. K-3（知识点 id 与版本无关）与 `data-platform-mastery.md`、进度迁移相关，是中/大事，建议总监单独决定。
4. 验收口径（对应 EN-T-273 的「换回另一版本只需换数据」）：放入第二份测试用目录（例如只有 2 章、课名不同）后，入口不改代码即可显示并通过。

## 未覆盖
- 未逐条审阅 JSON 内题干文字（K-2）。
- 未审查 android/ios/web 平台壳（无课本内容）。
