# 语文写死课本内容核查报告（CH-68）

依据：决定 0082 第 9～12 条（真人 2026-12-17：以后要开发其他出版社版本，只换数据就能换版本、换册）。
范围：`apps/chinese` 的 lib、test、tool、assets、pubspec、mastery-rules。本行只核查，不改代码。
对照：共通 S-54-a 契约（`docs/architecture/shared/textbook-edition-contract.md`）核查时尚未落地，下文「应抽成」按 WBS 中 S-54-a 的描述（版本→册→单元→课，路径 `assets/<版本>/<册>/…`）推断；契约落地后须复核一次路径。

改动量：S 小于半天，M 约 1 天，L 2 天以上。

## 一、代码（lib）

| # | 位置 | 写死内容 | 应抽成 | 量 |
|---|---|---|---|---|
| 1 | `lib/domain/textbook_toc.dart`（`chineseTextbookLessons`） | 统编版三年级上册八个单元的课次与课题 | `assets/<版本>/<册>/toc.json`（单元→课：课次、课题），按所选版本与册加载；该文件只留解析 | M |
| 2 | `textbook_toc.dart` `chineseStoryLabel` | 「第 1–3 章 = 第一单元第 1–3 课，第 4–10 章 = 第二至第八单元」 | 剧情章与单元、课的对应写入 toc.json（`storyChapters`） | S |
| 3 | `textbook_toc.dart` `_cnNumerals`、`chineseUnitLabel` | 单元最多十个，「第N单元」叫法 | 叫法模板进册元数据；数字转中文保留为通用函数 | S |
| 4 | `entry.dart:762` | 界面字面量「三年级上册」 | 册元数据 `title` | S |
| 5 | `entry.dart:81-85` `currentChineseUnit = 1`、`chineseUnitCount = 8` | 起始单元、单元总数 | 单元总数取 toc.json；起始单元取进度或「今日小任务」 | S |
| 6 | `entry.dart:104` `storyChaptersOf` | 第 1 单元三章、第 N 单元为第 N+2 章 | 同 #2，读 `storyChapters` | S |
| 7 | `entry.dart:307` `_unlocked`，`unit == 1` | 第 1 单元默认开放 | 以「册内第一个单元」判断 | S |
| 8 | `entry.dart:430` `_storiesOfLesson`，`unit == 1` | 第 1 单元每课一章，其他单元挂第一课 | 同 #2，数据声明每课挂的剧情章 | S |
| 9 | `entry.dart:133-137, 242-246`、`ChineseEntry.loader/wordChainLoader/unitLoader` | 第 1 单元独立加载器，其他单元走 `unitLoader(unit)` | 统一为 `loadUnit(版本, 册, 单元)`，测试注入点合并 | M |
| 10 | `lib/data/unit_loader.dart:12-13, 33-34` | 路径 `assets/data/chinese-unit$unit*.json` | `assets/<版本>/<册>/unit$N*.json`，路径拼接集中一处 | S |
| 11 | `lib/data/story_loader.dart:27-28` | 路径 `chinese-story-ch$chapter.json` | `assets/<版本>/<册>/story/ch$N.json` | S |
| 12 | `entry.dart:45-46` | `chinese-knowledge-points.json` 路径 | `assets/<版本>/<册>/knowledge-points.json` | S |
| 13 | `lib/domain/knowledge_map.dart:38` | 知识点编号前缀写死 `chinese.g3.v1.u<NN>` | 年级与册由册元数据传入，沿用 `mastery_publisher.dart:14` 的格式校验 | S |
| 14 | `lib/domain/chinese_progress.dart:10,54` 进度键 `chinese.<userId>.unit<N>.progress` | 键只含单元号，换册或版本会串档 | 键加版本与册；旧键迁移读取，缺省视为统编三上，须与 S-54-a 记忆规则一致 | M |
| 15 | `chinese_unit1_adapter.dart`（文件名、类名）、`radical_pick_adapter.dart`、`sentence_fill_adapter.dart`，`unit` 缺省 `?? 1`（`:178`） | 名称带 unit1，缺省按第 1 单元 | 改名为 `unit_data`，缺省改为报错；纯重命名但波及所有 import 与约 14 个测试，建议单独一个 PR 且最先做 | M |
| 16 | `lib/data/concept_animations.dart` | 概念动画脚本只对应第 1 单元（来源 `chinese-unit1-animation-scripts.md`） | 动画挂在知识点或课上，随册数据加载；是否含课本内容待逐条核对 | M（待估） |
| 17 | `pubspec.yaml:29-51` | 逐章列出 `assets/art/story/ch1..10`、`assets/voice/ch1..10` | 按版本与册的目录声明，新增册不改逐章清单 | S |

## 二、数据与资源

| # | 位置 | 写死内容 | 应抽成 | 量 |
|---|---|---|---|---|
| 18 | `assets/data/chinese-unit1..8.json`、`-wordchain-items.json`、`chinese-story-ch1..10.json`、`chinese-knowledge-points.json` | 文件名无版本与册 | 迁到 `assets/<版本>/<册>/`，文件内带 `edition`、`grade`、`volume`（`tool/gen_kp_map.py` 已读 grade、volume，需确认各 json 是否齐全） | M |
| 19 | `assets/art/story/ch*`、`assets/voice/ch*` | 目录按章号 | 同 #18，挪入册目录，插画与音频清单入数据文件 | M |
| 20 | `mastery-rules/chinese.json`、`chinese-xp.json` | 无课本内容 | 无需改 | 0 |
| 21 | `docs/data/chinese-g3a-*.json`、`chinese-unit*.json`（与 assets 拷贝同源） | 文件名含 g3a | 随 #18 迁到 `docs/data/<版本>/<册>/`；hub 若引用须先在 #3293 留痕 | S |

## 三、脚本（tool）

| # | 位置 | 写死内容 | 应抽成 | 量 |
|---|---|---|---|---|
| 22 | `tool/gen_kp_map.py:3,17` | 注释与输入固定三年级上册（前缀已由 json 的 grade、volume 拼出） | 输入输出路径参数化（版本、册） | S |
| 23 | `tool/gen_ch1_voice.py`、`gen_ch2_voice.py`、`gen_ch3_voice.py`、`gen_ch4_10_voice.py` 与四个 `chinese-ch*-voice.yml` | 按章写死，注释写「三年级学生」 | 合并为按册清单驱动的脚本，章清单取自数据 | M |

## 四、测试

| # | 位置 | 写死内容 | 应改为 | 量 |
|---|---|---|---|---|
| T1 | `test/asset_sync_test.dart:6-8` | 只比对 `chinese-unit1.json` 与 `docs/data` | 遍历册目录全部文件做同源比对 | S |
| T2 | `test/textbook_toc_test.dart` | 断言具体课题、`chinese-unit$n.json` 路径 | 校验 toc.json 结构（单元与课次连续、与单元数据一致），具体课题只在该册数据校验里出现 | M |
| T3 | `test/story_ch1..ch10_test.dart`、`story_ch*_verify_test.dart`、`story_u2_u8_verify_test.dart`、`story_asset_check_test.dart` | 按 ch1..ch10 逐文件写，含具体剧情断言 | 合并为按册遍历章清单的契约测试 | L |
| T4 | `test/unit2_import_test.dart`～`unit8_import_test.dart`、`unit_loader_test.dart` | 每单元一个导入测试 | 合并为按册遍历单元的参数化测试 | M |
| T5 | `test/mastery_publisher_test.dart:18`、`knowledge_points_test.dart` | 样例 `chinese.g3.v1.u01.k001` | 样例属格式校验可保留；另加知识点前缀与册元数据一致性断言 | S |
| T6 | 约 14 个测试（`lesson_entry_test`、`entry_*_test`、`scripted_playtest_test`、`unit_progression_playtest_test` 等）中的「三年级」「第N单元」「大青树」字面量 | 界面文案、课题字面量 | 从 toc.json 取，跟随 #1、#4、#9 同步改 | M |
| T7 | 多个测试直读 `assets/data/chinese-unit$n.json` | 路径写死 | 统一测试辅助函数取路径，换册只改一处 | M |

## 五、小结与建议修复行（供总监排）

1. 顺序：先做 #15 重命名（单独 PR，减少后续冲突）；S-54-a 落地后再做路径与数据迁移（#10～#13、#17～#19、#21）；再做目录数据化与入口（#1～#9）；然后进度键迁移（#14）；最后测试改造（T1～T7）与脚本合并（#22、#23）。
2. 风险最高：#14（已存进度迁移）、#9（加载器合并）、#15（波及面大）。
3. 粗估合计 9～10 天：代码约 4、数据迁移约 1.5、脚本约 1、测试约 3。可拆为 A 路径与数据迁移、B 目录数据化与入口、C 进度键迁移、D 测试改造、E 脚本合并。
4. 未逐项核对：各章节 json 是否都带 `grade`、`volume`（#18）；概念动画是否含课本内容（#16）。A 行开工时先补查。
5. 不在语文范围但换版本时受影响：`apps/hub` 学科入口签名（S-52-c），已在 S-54-a 范围。

## 六、处理情况（CH-69-c 补齐，2026-12-20）

- 已处理：#1～#9（toc.json 与入口读目录）、#10～#13、#17～#19、#21（路径迁移到 `assets/<版本>/<册>/`）；#15（`unit` 缺省 `?? 1` 与构造器缺省 1 已删除，数据缺 `unit` 即报错，本轮）；#14 进度键含版本、册；#16 概念动画进册目录；T1～T7、#22、#23（CH-69-e）。
- 保留：#20 规则文件无课本内容；知识点样例 id `chinese.g3.v1.u01.k001` 属格式校验样例（T5）。
- 另：`story_page.dart` 原写死的第 1～10 章配音待重做名单，改为章数据 `voiceStale` 字段，随章 json 与 docs/data 同源。
