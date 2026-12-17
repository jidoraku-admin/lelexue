# 语文写死课本内容核查报告（CH-68）

- 日期：2026-12-17；范围：apps/chinese 的 lib、test、tool、assets、mastery-rules；依据：决定 0082 第 9～12 条与共通 S-54-a。S-54-a 契约文档（`docs/architecture/shared/textbook-edition-contract.md`）尚未发布，本次按 WBS 中 S-54-a 的口径核查：数据按「版本→册→单元→课」组织，代码不得写死版本、册别、单元名与课本内容。契约发布后，总监另排的修复行需再对一遍路径约定。
- 本行只核查，不改代码。改动量：小（≤0.5 天）、中（0.5～2 天）、大（>2 天）。
- 现状：数据只有「统编版三年级上册」一册；目标是换版本或换册只换数据。

## 一、代码中的问题

| # | 位置 | 写死的内容 | 应抽成 | 改动量 |
|---|---|---|---|---|
| 1 | `lib/domain/textbook_toc.dart` `chineseTextbookLessons` | 8 个单元共 26 课的课次与课题；文件头注明「统编版语文三年级上册」 | 册目录数据 `assets/<版本>/<册>/toc.json`（单元→课次、课题）；代码只读目录。`docs/data/chinese-g3a-unit-chars.json` 已含同样信息，可作数据源 | 中 |
| 2 | `lib/domain/textbook_toc.dart` `chineseStoryLabel` | 第 1–3 章对应第一单元第 1–3 课，第 4–10 章对应第二至第八单元（按章号推算单元） | 剧情数据里写明所属单元与课（`unit`、`lesson`），标题由目录生成 | 中 |
| 3 | `lib/entry.dart:762` | 界面文案「三年级上册 · …」 | 目录数据的册名字段 | 小 |
| 4 | `lib/entry.dart:82,85` `currentChineseUnit = 1`、`chineseUnitCount = 8` | 起始单元与单元总数 | 目录单元列表长度；起始单元取目录第一项，或由 hub 传入 | 小 |
| 5 | `lib/entry.dart:104` `storyChaptersOf` | 第 1 单元为章 1–3，其余单元为 `unit+2` | 目录数据中每单元的剧情章清单 | 中 |
| 6 | `lib/entry.dart:307` `unit == 1 \|\| _unitComplete(unit-1)` | 第 1 单元永远解锁 | 目录第一项解锁（按目录顺序，不比单元号） | 小 |
| 7 | `lib/entry.dart:243,246,430` `unit == currentChineseUnit` / `unit == 1` | 第 1 单元走专用加载器，其他单元走通用加载器；第 1 单元每课一章、其他单元放在第一课 | 所有单元走同一加载器；剧情挂课由数据（#5）决定，删除第 1 单元特例 | 中 |
| 8 | `lib/data/unit_loader.dart:12,33`、`lib/data/story_loader.dart:27` | 路径 `assets/data/chinese-unit$unit.json`、`chinese-story-ch$chapter.json`，没有版本、册层 | 按契约路径 `assets/<版本>/<册>/…`；入口接收 hub 传入的版本与册，缺省为统编版三上 | 中 |
| 9 | `lib/ui/story_page.dart:22,108` | 音频、插画路径 `assets/voice/ch$chapter/…`、`assets/art/story/ch$n/` | 路径带版本与册前缀，或由剧情数据给出相对路径 | 小 |
| 10 | `lib/domain/knowledge_map.dart:38` | 兜底知识点编号写死 `chinese.g3.v1.u…` | 年级、册取自当前册数据 | 小 |
| 11 | `lib/domain/chinese_progress.dart:54`、`lib/data/progress_sync.dart:11` | 进度键 `unit<N>.progress`、同步单元码 `chinese:u<N>` 不含版本与册；换册后单元号重复会串进度 | 键里加入版本与册，并带旧键读取迁移（涉及已有学生进度，需谨慎） | 中 |
| 12 | `lib/domain/chinese_unit1_adapter.dart`、`radical_pick_adapter.dart`、`sentence_fill_adapter.dart`、`reading_session.dart` | 名称与注释绑定 `chinese-unit1.json`；适配器逻辑只解析通用结构，不含内容 | 仅改为通用名，无逻辑改动 | 小 |
| 13 | `lib/data/concept_animations.dart`（370 行） | 概念动画脚本直接写在 Dart 里，来源是第一单元动画脚本文档 | 动画脚本数据文件，按册放置；代码只播放 | 大 |
| 14 | `mastery-rules/chinese.json`、`assets/data/chinese-knowledge-points.json` | 知识点编号全是 `chinese.g3.v1.u..`，只含本册 | 属数据；换册时每册一份，按选定册加载（与 #8 一并） | 小 |
| 15 | `tool/gen_kp_map.py`、`tool/gen_ch*_voice.py`、`tool/*.yml` | 生成脚本按 ch1～ch10 章号与本册路径 | 参数化版本与册；章号取自剧情数据 | 中 |

## 二、测试中的问题

| # | 位置 | 写死的内容 | 应抽成 | 改动量 |
|---|---|---|---|---|
| T1 | `test/textbook_toc_test.dart` | 断言具体课题与第一至第八单元，直读 `docs/data/chinese-g3a-unit-chars.json` | 改为通用断言（目录与字符表一致、课次连续、单元非空），对每册数据循环 | 中 |
| T2 | `entry_e2e_test`、`lesson_entry_test`、`entry_growth_panel_test`、`entry_minor_notice_test`、`unit_progression_playtest_test`、`concept_animation_test`、`pinyin_verify_test` | 「三年级上册」文案、课题名、`currentChineseUnit`、`chineseUnitCount`、`chineseTextbookLessons`（共 9 处引用） | 名称与单元数取自目录数据 | 中 |
| T3 | `story_ch1_test` … `story_ch10_test`、`story_*_verify_test`、`story_u2_u8_verify_test` | 每章一个测试文件，直读 `docs/data/chinese-story-ch<N>.json` 与 `chinese-g3a-*.json` | 一个遍历剧情数据清单的契约测试；字符表路径取自册目录 | 大 |
| T4 | `unit2_import_test`、`radical_verify_test`、`sentences_verify_test`、`*_items_contract_test` | 按第 1、2 单元与本册字符表 | 遍历目录里的全部单元 | 中 |

## 三、不属于问题的项

- 单元学习步骤 `chineseSteps`（字义→句中运用→举一反三→阅读）是语文玩法，不是课本内容，保留。
- 题目与字词内容在 `assets/data/*.json`，已是数据；其 `grade`、`volume`、`unit` 字段已有版本层雏形，只缺 `edition`（版本）字段。

## 四、汇总与建议顺序

1. 先做 #1、#2、#5、#7、#4、#6：目录数据化，单元、课、剧情挂课全部从目录读。
2. 再做 #8、#9、#14、#11：路径加版本与册，进度键加版本与册（#11 须带旧键迁移）。
3. 随后 #3、#10、#12 与测试 T1～T4；#13、#15 最后做。
4. 完成标准：新增一册的数据目录（目录、字词、剧情、知识点映射）后，不改 Dart 代码即可进入并通过全部契约测试。

数量：代码问题 15 项；测试问题 4 类（约 30 个测试文件）。
