<!-- 附录：chinese 分报告，生成于 2026-12-30，基于 main e44163d85；试验代码在云端临时工作树，未提交 -->
# 语文（apps/chinese）换册核查报告（2026-12-30，基于 main e44163d85）

## 结论：补几处就能换
- 数据层已基本按「assets/<版本>/<册>/」组织，单元数、课名、剧情章都读 toc.json，路径集中在 lib/data/asset_paths.dart。
- 实测：造了一册假册 tongbian/g3b（1 单元 2 课），用 `buildSubjectEntry(edition:'tongbian', volume:'g3b')` 在 widget 测试里能进入入口、看到册名和课名、点进第 1 课、点开「字音配对」步骤，无异常。
- 但「选到这册」这一步现在做不到（hub 缺 editionsAsset，语文没有 editions.json），且有几处只在第二册才暴露的写死，下面列出。
- 考试与成长（assets/exam、growth/）数据存在，但语文代码里没有任何地方读取它们（见 B7），换册时这部分无从谈起，需要先接入。

## 一、写死清单（文件:行 → 应抽成 → 改动量）
| # | 位置 | 现状 | 应抽成 | 量 |
|---|---|---|---|---|
| A1 | 缺 apps/chinese/assets/editions.json；apps/hub/lib/registry.dart:168-171 语文只有 volumeEntry，没有 editionsAsset | hub 选册导航读不到语文有哪些册，只能走缺省册 | 加 editions.json（契约 1.3），registry 补 editionsAsset；check_edition_contract.py 现报「未迁移」 | 小 |
| A2 | lib/data/asset_paths.dart:10、lib/domain/textbook_toc.dart:13 | 缺省册 'g3a' 写在两处 | 缺省取自 editions.json 的 defaultEdition/defaultVolume，两处合一（契约检查报 H3） | 小 |
| A3 | toc.json（语文自己的目录） vs 契约的 catalog.json | 文件名、结构不同于契约 1.4（单元用 `unit` 整数，课用 `no`，无 files 声明） | 要么在契约里认可 toc.json 为语文的目录名，要么加适配；check_edition_contract.py 当前不认 toc.json | 小～中（先定口径） |
| A4 | lib/domain/knowledge_map.dart:41 | 兜底知识点编号写死 `chinese.g3.v1.uNN.k9xx`，换册后兜底作答会记到「三年级上册」名下 | 年级、册序号从当前册（toc 或 editions）取 | 小，但影响进度与掌握数据，须与共通确认编号规则 |
| A5 | lib/data/after_class_items.dart:14、garden_cards.dart:13、spot_items.dart:12、textbook_point_items.dart:14 | 4 个册内文件名写死 `chinese-g3a-…json`，路径虽带册目录，文件名仍带 g3a | 去掉文件名里的册码，或册码取当前册；否则新册必须沿用「g3a」文件名（实测就是这样才跑通） | 小 |
| A6 | lib/data/textbook_point_items.dart:123 | 园地题只读单元 1..8（`for u=1; u<=8`） | 取 toc.units | 小（单元超过 8 的册，如部分初中册会漏） |
| A7 | pubspec.yaml:35-100 | assets/tongbian/g3a/ 及其 art/story/ch1..ch10、voice/ch1..ch10 逐个目录登记 | 新册要新增一整段登记，章数不同要逐章写；可改为只登记到册目录并确认子目录是否递归（Flutter 不递归，需逐层） | 中（每册必改，契约允许，但容易漏，建议脚本生成+契约检查） |
| A8 | lib/domain/textbook_toc.dart:171-176 | 单元叫法只支持 1..10 个中文数字，超过退化为「第 11 单元」 | 通用中文数字函数 | 小 |
| A9 | lib/entry.dart:~1579 `_unit != 1` | 汉字工坊只在第 1 单元；入口当前关闭（_workshopEntryEnabled=false） | 若重启用，改由数据声明 | 小（暂不影响） |
| A10 | lib/entry.dart:110-130、mastery-rules/chinese.json | 掌握规则按学科而非册，已不含单元写死 | 无需改 | — |
| A11 | 进度键 lib/domain/chinese_progress.dart:67-73 | 已带 `<版本>.<册>.unitN`，并兼容旧键 | 无需改（已分册） | — |
| A12 | lib/data/char_voice.dart:32 | 单字读音按码位存 voice/chars/，与册无关 | 无需改（可跨册共用） | — |

## 二、数据与脚本里写死本册
| # | 位置 | 说明 | 量 |
|---|---|---|---|
| B1 | assets/exam/chinese-g3a-*（exam-spec、8 单元 exam-items 与 kp-list） | 在册目录之外（assets/exam/）、文件名带 g3a；exam-spec 的 editionId 是 `pep`，与语文的 `tongbian` 不一致，是现成的数据错误 | 中 |
| B2 | kp 编号体系 `chinese.g3.v1.uNN.kNNN`（学习数据、kp-list、knowledge-points.json、exam-rules） | 编号里年级 g3、v1 在换册时必须变；mastery_publisher.dart:14 的正则允许 `g\d+.v\d+`，可接受新编号 | 数据中；规则要共通定 |
| B3 | tool/*.py 8 个脚本（gen_kp_map、add_char_cards、gen_word_cards、gen_write_chars、gen_char_voice、gen_story_voice、gen_lesson_art、gen_lesson_kp_map）含 g3a 路径；tool/data/stroke-medians-g3a.json | 生成脚本按三上写死 | 中（参数化册码） |
| B4 | .github/workflows/chinese-ch*-voice.yml | 配音工作流按章写死 | 中 |
| B5 | 笔顺 `strokes` 写在 chinese-learn-unitN.json 的 charCards 里，数据来源 Make Me a Hanzi（Arphic 许可，要保留修改声明） | 新册新字要重新摘取并补许可声明 | 中 |
| B6 | 讲解片清单 chinese-film-manifest.json、chinese-explain-clips.json、toc.json 里的 storyFilm（url 指对象存储） | 册内数据，换册重做；成片本身是最重的内容 | 大（内容） |
| B7 | assets/<版本>/<册>/growth/（exam-rules、rank-ladder.volumes、codex-pages、theme）与 assets/exam/ | grep 全仓，语文代码与 hub 都没读这些文件，pubspec 只是登记了目录；考试（shared/lib/exam）在语文里没有接入点 | 需先接入再谈换册（共通+语文） |

## 三、实测步骤与断点
1. 在 /tmp/wt-chinese 复制 assets/tongbian/g3a/*.json 为 g3b，toc 改为 1 单元 2 课（册名「三年级下册（试验）」），保留 unit1、learn1、garden1、wordchain1、story ch1、knowledge-points、4 个 g3a 命名的文件；pubspec 加 `assets/tongbian/g3b/`。
2. 试验测试 test/zz_g3b_trial_test.dart（不提交）：用真实 rootBundle，调 buildSubjectEntry(volume:'g3b')。
3. 结果：入口出现册名与「试验课一」，点 lesson-1、step-match 均正常，无异常，通过。
4. 断点（没跑通或未能验证的）：
   - 选册：hub 里无入口（A1），只能直接传参。
   - 先试过只复制必需文件的做法：4 个 `chinese-g3a-*` 文件若改名为 g3b 就读不到，进不了园地/课后题/找错/教材点题（A5，由读取代码推出，未单独复现）。
   - 考试、成长：无代码可测（B7）。
   - 完整通关（练完所有步骤、闯关、获星、掌握上报）未做，只验证到进入第一个玩法；原因是假数据只剪了结构，内容仍是三上第 1 单元的真数据，不宜用来判星级。
   - 兜底 kp 编号写死（A4）与知识点正则可接受新编号，均由读代码得出，未跑。

## 四、要补的改动清单（共用部分列给总监排）
语文自己做：A1（editions.json）、A2、A4（待共通定编号）、A5、A6、A7（登记脚本化）、A8、B1、B3。
共通/总监排：registry.dart 补语文 editionsAsset（hub，共通）；kp 编号里年级与册序号的规则（B2）；toc.json 是否纳入契约（A3）；考试与成长数据的接入方式（B7，shared/lib/exam）；check_edition_contract.py 对语文的口径。

## 五、一册完整内容要准备的数据清单（谁做）
| 数据 | 位置（册目录下） | 谁做 |
| 目录与册信息 | toc.json、editions.json 一行 | 循环生成，人工核对页码（教材原文只作内部核对） |
| 字词表、生字（含拼音、部首、结构） | chinese-unitN.json | 循环生成 + 人工核对 |
| 笔顺 | learn 里 charCards.strokes | 脚本摘取（Make Me a Hanzi），补许可声明 |
| 学习讲解（先学后练） | chinese-learn-unitN.json | 循环生成，自写不抄原文 |
| 题目：配对、接龙、句中选词、举一反三、阅读、找错、园地、课后题、教材点题 | chinese-unitN*.json、wordchain、garden、spot、after-class、textbook-point | 循环生成 + 审核泳道逐题核对 |
| 知识点与对照 | chinese-knowledge-points.json、kp-list | 脚本生成 + 人工核对 |
| 考试题 | exam/…-exam-items.json、exam-spec | 循环生成（先要有接入） |
| 剧情章文字、配音、剧情图 | chinese-story-chN.json、voice/chN、art/story/chN | 文字循环生成；配音与图走私有库 |
| 课图、单元缩略图 | lesson/*.svg、thumb/ | 脚本 + 私有库 |
| 单字读音 | voice/chars/（跨册共用，只补新字） | 私有库/脚本 |
| 讲解片与字幕 | film-manifest、explain-clips、storyFilm | 私有库出片，总监自查定稿 |
| 概念动画 | chinese-concept-animations.json | 循环生成 |
| 成长数据 | growth/*.json | 循环生成（先有接入） |
| pubspec 登记 | pubspec.yaml | 脚本 |

## 六、建议
语文换册最省事的样板是同版本相邻册（统编版三下），文件结构与三上一致；先做 A1、A4、A5、A6、A7，再做一册内容。
