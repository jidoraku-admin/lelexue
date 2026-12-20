# CH-68 写死课本内容核查报告（apps/chinese）

日期：2026-12-17。依据：决定 0082 第 9～12 条；对照共通 S-54-a「版本→册→单元→课」契约（契约文件 docs/architecture/shared/textbook-edition-contract.md 截至本报告尚未合并，口径取自 WBS S-54-a 行，契约落地后需复核一次）。
范围：只核查，本行不改代码。改动量：小＝1 个文件内改；中＝2～5 个文件；大＝跨层或需迁移数据。

## 一、代码（lib/）

| # | 位置 | 写死内容 | 应抽成 | 改动量 |
|---|------|----------|--------|--------|
| 1 | lib/domain/textbook_toc.dart `chineseTextbookLessons` | 统编版三年级上册 8 个单元、26 课的课次与课题 | `assets/<版本>/<册>/toc.json`（单元→课：课次、课题） | 中（改成运行时加载，调用方 entry.dart 随之异步化） |
| 2 | textbook_toc.dart `chineseStoryLabel` | 第 1–3 章对应第一单元三课、第 4–10 章对应第二至八单元 | 章与单元、课的映射放进目录数据（story 字段） | 小 |
| 3 | textbook_toc.dart 文件头、`_cnNumerals` | 「统编版语文三年级上册」；中文数字最多到十（超过十回退阿拉伯数字，可接受） | 版本名、册名取自目录数据的 meta | 小 |
| 4 | lib/entry.dart:762 | 界面文案 `'三年级上册 · …'` | 目录 meta 的册名 | 小 |
| 5 | entry.dart:85 `chineseUnitCount = 8`、:82 `currentChineseUnit = 1` | 单元数 8、默认起始单元 | 单元数由目录长度得出；默认册、默认单元由 hub 传入（S-54-a 第②点，缺省人教/统编当前册） | 小 |
| 6 | entry.dart:104 `storyChaptersOf`、:430 `_storiesOfLesson` | 第 1 单元三章、其余单元章号=单元号+2；第 1 单元按课号≤3 对应章 | 目录数据中每课列出剧情章 id | 中 |
| 7 | entry.dart:307 `_unlocked` | `unit == 1` 写死首单元免解锁 | 取目录第一个单元 | 小 |
| 8 | lib/data/unit_loader.dart:12、:33 | 资源路径 `assets/data/chinese-unit$unit.json`、`…-wordchain-items.json`（无版本、册层） | `assets/<版本>/<册>/unit<n>.json`，加载函数增加版本码、册码参数（缺省=当前册，保持入口签名） | 中 |
| 9 | lib/data/story_loader.dart:27 | `chinese-story-ch$chapter.json` | 同上，按版本、册路径 | 小 |
| 10 | lib/ui/story_page.dart:15 `staleChapters = {1..10}` | 按章号写死的配音待重做名单 | 章数据里的 `voiceStale` 标记 | 小 |
| 11 | story_page.dart:22、:108 | 配音 `assets/voice/ch$N/`、插画 `assets/art/story/ch$N/` | `assets/<版本>/<册>/voice、art/…` | 中（含移动资源文件） |
| 12 | pubspec.yaml:28–51 | 逐章列出 art、voice 目录共 20 项 | 按版本、册目录声明（或生成） | 小 |
| 13 | lib/data/progress_sync.dart:11 `chinese:u$unit` | 进度单元码不含版本、册，换册后会与当前册混淆 | `chinese:<版本>:<册>:u$unit`；旧码 `chinese:u<n>` 视为人教/统编三上，需兼容迁移 | 大（涉及进度数据与数据平台读取，须与共通协调） |
| 14 | lib/domain/lesson_progress.dart `lesson<N>.<step>` | 课号为全册连续编号，不含册，换册后键冲突 | 进度已按册分隔后（#13）可沿用；否则键加册前缀 | 随 #13 |
| 15 | lib/domain/knowledge_map.dart、tool/gen_kp_map.py | 知识点映射按「单元·步骤·题目 id」，无版本、册层；生成脚本写死三上数据 | 映射文件放册目录，脚本以版本、册为参数 | 中 |
| 16 | lib/data/concept_animations.dart | 第一单元概念动画脚本，内容绑定三上第一单元的字词 | 动画脚本进册目录数据；绑定字词的部分用数据引用 | 中 |
| 17 | lib/domain/chinese_unit1_adapter.dart、sentence_fill_adapter.dart、radical_pick_adapter.dart、reading_session.dart | 类名与注释绑定 `chinese-unit1.json`（逻辑已按 unit 参数通用） | 重命名为 unit 通用（改名为主，无逻辑改动） | 小 |
| 18 | mastery-rules/chinese.json、chinese-xp.json | 经核查为学科规则，不含课本内容 | 无需改动 | 无 |

## 二、数据与目录（assets/、tool/）

| # | 位置 | 说明 | 应抽成 | 改动量 |
|---|------|------|--------|--------|
| 19 | assets/data/ 27 个文件 | 平铺命名 `chinese-unit<n>`、`chinese-story-ch<n>`，docs/data 另有 `chinese-g3a-*`（含版本册码）；两套命名不一致 | 统一为 `assets/<版本>/<册>/…`，docs/data 同名同路径 | 大（移动文件、同步 docs/data 与资源同源测试） |
| 20 | assets/voice、assets/art/story 按章号 | 见 #11 | 同 #11 | 含于 #11 |
| 21 | tool/gen_ch*_voice.py 与 tool/chinese-ch*-voice.yml | 脚本按章号命名，旁白注释写「三年级学生」 | 脚本以册目录与章 id 为参数，年级措辞取 meta | 中 |

## 三、测试（test/）

| # | 位置 | 写死内容 | 应抽成 | 改动量 |
|---|------|----------|--------|--------|
| 22 | test/textbook_toc_test.dart（15 处） | 断言具体课题、26 课、课次区间 | 改为校验目录数据的结构（课次连续、每课有题）；具体课题断言留在数据同源测试 | 小 |
| 23 | test/unit2_import_test.dart～unit8_import_test.dart（各 8 处）、test/story_ch1～ch10 系列、story_u2_u8_verify_test.dart | 按单元号、章号逐个文件，断言三上具体字词 | 合并为按目录数据遍历的参数化测试，具体字词核对放数据校验脚本 | 大（约 25 个文件） |
| 24 | unit_loader_test、loader_regression_test、asset_sync_test、unit_progression_playtest_test、entry_*_test、lesson_entry_test、story_page_test 等 | 直接引用 `chinese-unit<n>.json` 路径、`unit: 1`、章号 1–10 | 经加载函数的版本、册参数；路径用常量 | 中 |
| 25 | test/*_verify_test.dart、*_param_test.dart、*_items_contract_test.dart | 读取 docs/data/chinese-g3a-* 固定文件 | 路径取自目录数据；契约检查逐册执行 | 中 |

## 四、结论与建议修复顺序（由总监另排修复行）

1. 先做目录数据化（#1～#5、#7）：新增 toc.json 并让 entry 读目录，改动量中，是后续所有项的基础。
2. 再做资源路径与加载器（#8、#9、#11、#12、#19）：引入 `assets/<版本>/<册>/`，缺省当前册，入口签名不变。
3. 进度单元码（#13、#14）须与共通、数据平台协调后做，并保留旧码兼容。
4. 最后改测试（#22～#25）与工具脚本（#15、#21），以「遍历目录数据」的参数化测试替代按单元、章逐文件测试。
5. 只换数据验证：修复后加一个「第二册假数据」测试（临时目录放一份最小目录与单元数据，不改代码即可进入学习），作为契约检查。

合计：代码 17 项需改、规则 1 项无需改、数据 3 项、测试 4 类；大改动 3 项（#13/14 进度码、#19 数据迁移、#23 测试合并）。

## 五、处理情况（CH-69-c 补齐，2026-12-20）

- 已处理：#1～#7（toc.json 与入口，CH-69-b）；#8、#9、#11、#12、#19、#20（`assets/<版本>/<册>/` 与 `asset_paths.dart`）；#10（`staleChapters` 删除，改读章数据 `voiceStale`，本轮）；单元号缺省 `?? 1` 删除，数据缺 `unit` 报错（本轮）；#13、#14（进度码含版本、册）；#16（概念动画进册目录）；#15、#21、#22～#25（CH-69-e）。
- 保留并注明理由：#3 中文数字最多到十，超过回退阿拉伯数字，属通用函数；#17 类名改名已随 CH-69-b/e 处理，余留注释无逻辑影响；#18 规则文件无课本内容。
- 假册验证：`test/volume_swap_contract_test.dart`（加载器按假版本、册读数据）与 `test/textbook_toc_test.dart`（假册目录经 tocLoader 进入入口，断言单元栏与课列表来自假册）。
