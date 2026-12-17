# 语文：写死课本内容核查报告（CH-68）

依据：决定 0082 第 9～12 条；WBS CH-68。口径取自 WBS S-54-a 的描述（共通的契约文档 `docs/architecture/shared/textbook-edition-contract.md` 尚未合并，合并后须按其口径复核一次）。
目标：以后开发其他出版社版本或其他册，只换数据（版本→册→单元→课，路径 `assets/<版本>/<册>/…`）、不改代码。本行只核查，不改代码。
现状：数据只有统编版三年级上册（g3a）一套，资源放在 `apps/chinese/assets/data/` 平铺目录。

改动量：S＝1～2 个文件内小改；M＝数个文件或需新数据文件；L＝跨层重构。

## A. 代码（apps/chinese/lib、tool、pubspec.yaml）

| # | 位置 | 写死内容 | 应抽成 | 改动量 |
|---|---|---|---|---|
| A1 | `lib/domain/textbook_toc.dart` `chineseTextbookLessons` | 八个单元的课次与课题（三年级上册目录）写在 Dart 常量里；文件头注明「统编版语文三年级上册」 | 数据目录 `assets/<版本>/<册>/catalog.json`（单元→课：课次、课题、剧情章）；Dart 只读数据 | M |
| A2 | `textbook_toc.dart` `_cnNumerals`、`chineseUnitLabel` | 单元叫「第×单元」且最多十个 | 目录数据带 `unitLabel`；数字转中文仅作兜底 | S |
| A3 | `textbook_toc.dart` `chineseStoryLabel` | 剧情章 1–3 对应第一单元三课，4–10 对应第二至第八单元（章号与单元号换算写死） | 目录数据里每个单元/课列出剧情章 id，标题由数据给出 | M |
| A4 | `lib/entry.dart:82,85` | `currentChineseUnit = 1`、`chineseUnitCount = 8` | 当前单元＝记住的进度；总数＝目录数据的单元数 | S |
| A5 | `entry.dart:104` `storyChaptersOf` | 「第 1 单元为第 1–3 章，第 N 单元为第 N+2 章」 | 目录数据的剧情章列表（同 A3） | S |
| A6 | `entry.dart:430` `_storiesOfLesson` | `unit == 1` 特判：每课一章，其他单元挂在第一课 | 目录数据里写剧情章挂在哪一课 | S |
| A7 | `entry.dart:133-137,243-246` | 第 1 单元走注入的 `loader`，其他单元走 `unitLoader`；`unit == currentChineseUnit` 分支 | 所有单元统一走按（版本,册,单元）读取的加载器，测试注入也用同一入口 | M |
| A8 | `entry.dart:307` | `unit == 1` 默认解锁，其余按上一单元完成解锁 | 「首个单元」由目录数据顺序决定 | S |
| A9 | `entry.dart:762` | 页头文案 `'三年级上册 · …'` | 目录数据的版本名与册名 | S |
| A10 | `lib/data/unit_loader.dart:12-13,33-34` | 路径 `assets/data/chinese-unit$unit.json`、`…-wordchain-items.json` | 路径由（版本,册）参数拼出，如 `assets/<版本>/<册>/unit$unit.json` | S |
| A11 | `lib/data/story_loader.dart:27-28` | 路径 `chinese-story-ch$chapter.json`（全书章号） | 同上，按（版本,册）分目录 | S |
| A12 | `entry.dart:45-46`、`lib/domain/knowledge_map.dart` | 知识点映射为单文件 `chinese-knowledge-points.json` | 每册一份，路径带版本与册 | S |
| A13 | `knowledge_map.dart:38` `_fallback` | 兜底知识点 id 写死 `chinese.g3.v1.u…` | 由目录数据的年级、册参数生成 | S |
| A14 | `lib/data/progress_sync.dart:11` | 同步单元码 `chinese:u$unit` 不含版本与册，换册会与旧进度冲突 | 单元码带版本与册；旧码按 g3a 兼容读取 | M |
| A15 | `lib/domain/chinese_progress.dart:51-54` | 本地存储键 `unit$unit.progress` 不含版本与册 | 键带版本与册，并迁移旧键 | M |
| A16 | `chinese_unit1_adapter.dart`、`radical_pick_adapter.dart`、`sentence_fill_adapter.dart` | 文件名、类名与注释带 unit1、`chinese-unit1.json`；逻辑本身与单元号无关 | 仅改名与注释，不涉及逻辑 | S |
| A17 | `lib/domain/mastery_publisher.dart:70` | 事件 id 校验格式本身已参数化；但调用方沿用 g3.v1 | 调用处改为从目录数据取年级与册 | S |
| A18 | `lib/data/concept_animations.dart` | 概念动画只对应第一单元脚本 | 动画清单纳入单元数据 | M |
| A19 | `pubspec.yaml` assets | 逐章列出 `assets/art/story/ch1..10`、`assets/voice/ch1..10` | 改为 `assets/<版本>/<册>/` 目录级声明，新增版本只加一行 | S |
| A20 | `tool/gen_ch*_voice.py`（4 个）、`tool/gen_kp_map.py` | 脚本名与路径写死章号与 `docs/data/chinese-story-ch{n}-voice-manifest.json`；`gen_kp_map.py` 前缀 `chinese.g3.v1` | 脚本接收（版本,册）参数，合并为一个通用配音脚本 | M |

## B. 数据（assets 与 docs/data）

| # | 位置 | 问题 | 应抽成 | 改动量 |
|---|---|---|---|---|
| B1 | `assets/data/` 平铺 | 文件名只有单元号或章号，无版本与册；换册会同名覆盖 | 迁到 `assets/<版本>/<册>/…` | M |
| B2 | `chinese-unitN.json` | 已有 `grade`、`volume` 字段（正确做法），缺 `edition`（版本码） | 补 `edition` 字段，随 S-54-a 契约 | S |
| B3 | `docs/data/` 中 `chinese-unitN.json`、`chinese-story-chN*.json`、`chinese-story-u2-u8.json`、`chinese-story-common-chars.json` | 未带版本与册（`chinese-g3a-*` 已带） | 统一命名带 `g3a`，并新增目录数据文件 | M |
| B4 | `assets/voice/chN/`、`assets/art/story/chN/` | 按章号，不带版本与册 | 迁入 `assets/<版本>/<册>/voice|art/` | M |
| B5 | `assets/art/*.svg` 角色图 | 与版本无关 | 保持公共，不迁移 | 无 |

## C. 测试（apps/chinese/test，约 57 个文件含单元号、文件名或课本内容）

| # | 位置 | 写死内容 | 应抽成 | 改动量 |
|---|---|---|---|---|
| C1 | `textbook_toc_test.dart:50-70` | 断言键为 1–8、`第二单元 · 剧情`、`第八单元 · 剧情` | 改为：目录数据与 `docs/data` 一致、单元数等于数据条数、标签等于数据字段 | M |
| C2 | `unit_progression_playtest_test.dart:157,254` | 引用 `chineseTextbookLessons[n]`、`chineseUnitCount` | 随 A1、A4 改为读目录数据 | S |
| C3 | `lesson_entry_test.dart:144`、`concept_animation_test.dart:116`、`entry_e2e_test.dart:32`、`entry_growth_panel_test.dart:23`、`entry_minor_notice_test.dart:20` | 引用 `chineseTextbookLessons[1]`、`currentChineseUnit` | 随 A4、A7 改为读目录数据的首个单元 | S |
| C4 | `unit2…unit8_import_test.dart`（7 个）、`story_ch1…ch10*_test.dart`、`story_u2_u8_verify_test.dart` | 文件名与断言按单元号、章号逐个写，含具体字词数量 | 合并为一个按目录数据遍历所有单元与章的契约测试；数量写进数据 | L |
| C5 | `*_items_contract_test.dart`（match、radical、wordchain、sentence_fill、timed、transfer_reading）、`words_verify_test.dart`、`pinyin_verify_test.dart`、`radical_verify_test.dart`、`lesson_item_counts_test.dart`、`knowledge_points_test.dart`、`loader_regression_test.dart` | 路径与文件名 `chinese-unit1…`、`g3a-unit1…` 写死；每课题数写在测试里 | 接收（版本,册）参数遍历目录数据；每课题数进数据 | M |
| C6 | `chinese_progress_test.dart`、`progress_sync_test.dart`、`asset_sync_test.dart`、`web_subpath_test.dart` | 断言键 `unit<N>.progress`、`chinese:u1` 与 `assets/data/` 路径 | 随 A10、A14、A15 改键与路径，增加旧键迁移用例 | M |

## D. 建议的后续修复行（供总监排期，本行不创建）

1. 目录数据与加载器：`catalog.json`＋A1～A3、A5～A12、A19（前置：S-54-a 契约合并）。建议拆两行：先目录与加载器，后资源迁移（B1～B4）。
2. 进度键与同步码带版本册并兼容旧键（A14、A15，M）。影响已有学生进度，须先于任何第二册上线。
3. 通用化脚本与测试（A20、C1～C6，L，可与第 1 项并行）。
4. 小改一批（A13、A16、A17、B2，S）。

最大风险：A14、A15（换册后进度串册）；其次是 C4（测试按单元逐个写，换版本需整体重写）。
范围：只列与课本内容、版本、册别、单元、课名相关的项；玩法逻辑常量不在此列。
