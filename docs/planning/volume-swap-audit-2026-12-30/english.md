<!-- 附录：english 分报告，生成于 2026-12-30，基于 main e44163d85；试验代码在云端临时工作树，未提交 -->
# 英语换册核查报告（2026-12-30，apps/english，基于 main e44163d85）

## 结论
**补几处就能换（但不是现在直接换）。** 题库、学习页、小游戏、单元地图、考场框架都按数据目录读，没有按单元号写死的玩法分支；
但「版本、册」这一层英语还没做：没有 editions.json、没有册级路径、进度键不分册，另有 7 处路径与第 1 单元专属内容写死。
假册试验：单元目录、课列表、学习页、小游戏入口都能出来；考场空白、本单元句型页悄悄显示 PEP 三上的内容，进度会与三上串用。

## 对照契约（textbook-edition-contract.md）
| 契约条目 | 英语现状 |
|---|---|
| 1.2 路径 assets/<版本>/<册>/ | 没做。现为 assets/data/<版本>/、assets/learn/<版本>/，**没有册这一层**；音频、插画、故事镜头不分版本 |
| 1.3 editions.json | 不存在（scripts/web/check_edition_contract.py 报「未迁移」） |
| 1.4 catalog.json | 无；等价物是 assets/data/pep/index.json（editionTitle + units[file,code,title,thumb]），代码已完全按它读（unit_index.dart:35-58），可原样升级成 catalog |
| 2.2 入口 edition/volume 参数 | english/lib/entry.dart:28 buildSubjectEntry 无此参数；hub registry.dart:152-157 英语没配 editionsAsset/volumeEntry，hub 选册层看不到英语 |
| 2.3 记忆、单选项跳过 | hub 侧已实现（edition_nav.dart），英语未接入 |
| 数据驱动 | 单元、课、词、句型、知识点 id、题库、学习脚本、卡片都是数据，满足 |

## 写死清单（文件:行 | 内容 | 应抽成 | 改动量）
1. lib/data/english_edition.dart:4 `englishEditionDir='pep'` 全局可变变量，只有版本、没有册 → 改成 (edition,volume) 上下文，由入口参数设定，路径 `assets/<ed>/<vol>/…` | 中
2. 所有 `englishEditionBase('assets/data'|'assets/learn')` 的调用点共 7 处（unit_index.dart:38/47/54、learn_content.dart:41、learn_script.dart:67、explain_page.dart:17/31、pep_extras_page.dart:26、pep_appendix_page.dart:25）→ 随 1 改，机械替换 | 小
3. 绕过版本目录、直接写 `assets/data/pep/…` 的：unit_sentences_page.dart:31（unit_sentences.json）、shop_page.dart:317（shop_goods.json）、story_repository.dart:12（story_open_u1.json）、review_hub_page.dart:28 与 dictation_page.dart:23（unitAsset 默认值 `assets/data/pep/unit1.json`）→ 改为经 catalog/版本上下文取路径 | 小
4. `assets/data/lesson_play.json`（lesson_list_page.dart:115、game_hub_page.dart:214）、`assets/audio/audio_index.json`（speech_player.dart:20、dictation_page.dart:58/116）不分版本：lesson_play 按单元键（unit1…）分、新册同名单元键会撞；audio_index 是全书一个 1010 条的词句→文件总表，新册会混进同一表 → 放进 `<ed>/<vol>/` | 中
5. 进度键 progress_store.dart:20 `english.<unitcode>.progress`，unitCode 是 "Unit 1"：三上与新册第 1 单元**同一个键，进度串用**（掌握记录 kp id 带版本，不受影响）→ 键加 `<ed>.<vol>`，旧键缺省读作 pep.g3a | 中（需兼容旧数据与服务端同步）
6. 第 1 单元专属内容写死：unit_map_page.dart:576 `endsWith('unit1.json')` 才显示「新学讲解」（概念动画 001～006 只有三上）；collection_content.dart:26 `bossRewards` 只有 'Unit 1'；story_repository.dart:12-76 开场故事 u1 镜头、配音名单写死；art/concept/00N 与 voice/u1 路径写在 ui 里（concept_animation_00N_page.dart）→ 抽成 catalog 的 intro/concepts/bossReward 字段；新册第 1 单元会错误显示三上概念动画与三上装饰奖励 | 大
7. pubspec.yaml:37-65 逐目录登记 assets/data/pep/…、assets/art/pep/…，新册需新增登记（契约允许只改 pubspec） | 小
8. content_entry.dart:62 知识点编码提示 `english.g3.v1.u01.k001` 与实际 `english.g3.pep.u01.k001` 不一致（文案，年级写 g3 不能区分 g3a/g3b，要与共通对齐 id 规则） | 小
9. 测试里写死三上：pep_catalog_data_test、lesson_catalog_test（六单元、三课）、unit_list/acceptance_entry_test（'Unit 1 Making friends'）等约数十个文件 → 改数据驱动 | 中～大
10. 考试题文件 assets/data/exam/en-pep-g3a-unit01-exam-items.json：英语 lib、test、hub 中均无读取者（只是数据落地）；考场切磋读 `<版本目录>/exam_hall.json` + `listen_place.json`，考试规则读 data/pep/growth/exam-rules.json（不随册变）。「期末/整册考试」的册级配置英语尚无 | 待设计

## 实测（/tmp/wt-english，试验代码不提交）
做法：用 PEP 三上第 1 单元数据的结构改出假册 `assets/data/fkb`、`assets/learn/fkb`（1 单元「Fake Zoo」、2 课，句中词换成自编的 zibble/zar 等；单词表里加引号的词没替换，不影响结构验证），pubspec 登记，把 englishEditionDir 设为 fkb，flutter test（Flutter 3.50.4）：
- 选到：UnitIndex 读到假册，单元页顶部显示「假版本三年级下（试验）」，只有 Unit 1 Fake Zoo 一张卡。通过。（注意：只能靠改全局变量选到，没有任何界面或参数可切）
- 课列表：lesson-1、lesson-2 有，lesson-3 无（课数按数据，不是写死 3 课）。通过。
- 学：点「下一步：学」进学习页，9 屏内容来自假册 learn/fkb/unit1.json。通过。
- 练、闯：题库四类（听选、改写、补全对话、判断短文）按 `<单元>_<类型>.json` 读到；缺的游戏数据（listen_place 等）被 unavailableLessonGames 判为不可用，课内不显示，不崩。小游戏大厅 20 个入口照常列出。通过（降级而不是报错）。
- 单元验收题库 acceptance_bank 路径随单元文件走，能读到 fkb/question_bank/unit1_choose.json。通过（未跑完整验收流程）。
- 考场切磋：假册没有 exam_hall.json，页面**空白、无提示**。断点 exam_hall_page.dart:85-91，需要补 exam_hall.json、listen_place.json 并让缺数据时给出提示或隐藏入口。
- 本单元句型页：显示的是 **PEP 三上 Unit 1 的 10 条句子**（unit_sentences_page.dart:31 写死 pep 路径，按 "Unit 1" 取数）。静默串内容，最危险。
- 同一文件里连跑多个 testWidgets 时第 2、3 个偶尔找不到控件，单独跑通过，疑似测试间资源缓存，未深究（不影响结论）。
- 没做：真机选册（英语 hub 不出选册层，需先补 editions.json 与 registry 的 editionsAsset/volumeEntry）、语音、完整验收闯关流程。
- 构建、测试没有连续失败 3 次。

## 要补的改动清单（给总监排，英语侧；共用部分单列）
英语侧：①editions.json + 把 index.json 升级成 catalog 并移到 `assets/<ed>/<vol>/`；②englishEdition 改成 (edition,volume) 上下文，入口接 edition/volume 参数；③第 3 条里 5 处直写路径；④lesson_play、audio_index 分册；⑤进度键分册（含旧键兼容）；⑥第 1 单元专属（概念动画、开场故事、Boss 奖励）进 catalog；⑦缺数据时的降级提示（考场、句型页）；⑧测试数据驱动化。
共用（不由英语改，列给总监）：hub registry.dart 给英语加 editionsAsset 与 volumeEntry；kp id 的年级、册规则（g3 与 g3a/g3b、`pep` 位置）由共通定；契约检查脚本 check_edition_contract.py 对数学 catalog 误报 48 条（数学 catalog 用 no/title 而非 code，数据错误里的「单元码不合规」是格式与契约不一致，不是数学数据坏）；物理 editions.json 的 catalog 路径带 assets/ 前缀被判未 published。

## 一册完整内容要准备的数据清单（每种由谁做）
| 内容 | 文件 | 由谁做 |
|---|---|---|
| 目录、词表、句型、知识点 | catalog/index.json、docs 词表 | 循环生成，人工核对页码（课本 PDF 在 Lisa） |
| 单元数据（词、句、课、knowledgePoints、sentenceZh、blockSentences） | unitN.json、cards/unitN.json | 循环生成 |
| 题目 | question_bank 五类 + 单元选择题 | 循环生成，审核泳道核对 |
| 学习讲解页 | learn/unitN.json（+ letters/reading 等附录） | 循环生成 |
| 游戏数据 | ruin_puzzle、sentence_tap、match_clear、guess_sort、listen_place、dialogue_play、exam_hall、shop_goods、textbook_activities、treasure_match… 约 15 个 json | 循环生成（格式固定） |
| 配音：词、句正常与慢速 | audio/*.wav + audio_index、audio/slow | 私有库出（脚本 gen_pep_audio.py、gen_slow_audio.py），人工抽听 |
| 故事开场与知识点动画 | story_open_uN.json、concept 动画 | 私有库出图配音，讲解片走做片线程；动画绘制若有新题型要写代码 |
| 讲解片 | film_manifest、explain_manifest | 做片线程（jidoraku03） |
| 插画 | art/words（词图，三上 160 张）、units 缩略图 | 私有库出，人工核对 |
| 考试题 | exam items + exam_hall、listen_place、整册考试配置 | 循环生成；整册考试规则需先设计 |
| 知识点对照表 | docs/data/english-*-knowledge-points.json、kp_map | 循环生成，对照教材人工核对 |

## 建议样板
英语先做 **PEP 三年级下册**：教材已有（smartedu_pdfs，偏移 +5）、与三上同一框架、词图和音频制作线最成熟，且能顺带验证契约第 1～8 项；做完再做四上。
