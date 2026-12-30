<!-- 附录：chemistry 分报告，生成于 2026-12-30，基于 main e44163d85；试验代码在云端临时工作树，未提交 -->
# 化学：换册（下一册）核查与实测报告（2026-12-30，基于 main e44163d85）

范围：只读代码加本地试验；试验文件在 /tmp/wt-chemistry（未提交未推送）：assets/rj/g9b/（假册）、pubspec.yaml 加三行、test/zz_fake*_test.dart。

## 一、结论：补几处就能换（偏重）
- **数据层基本到位**：单元清单、课表、知识点、动画、玩法文件清单都读 `chemistry_units.json` / `chemistry_catalog.json`，路径经 `chemistryAssetPath` 拼 `assets/<版本>/<册>/`。假册 1 单元 2 课能被读到、首页出单元与课、点「认识 1★」能出题（实测）。
- **但册没接上入口**：入口、hub、导航三处都没把版本和册传进来，目前只能靠改静态变量选册。
- **玩法大半是九上专用**：实验配方台、倒水分类、净水器、氧气制取等页面按九上课本写成。九下（溶液、酸碱盐）和高中必修大多要**新写玩法页**，只有「题库、学习页、复习」通用部分能直接换数据。

## 二、实测（假册 `rj/g9b`，id 前缀 `chemistry.g9.v2.`，自编 1 单元 2 课 4 题 2 学习页）
1. 造 5 个文件：`data/chemistry_units.json`、`data/chemistry_catalog.json`、`data/chemistry_unit1_questions.json`、`learn/unit01.json`，pubspec 加 3 个目录。
2. 测试里把 `ChemistryEdition.current` 设为 g9b，pump `buildSubjectEntry`。
结果：
- 题目文件缺 `safetyTip` 会整页「题目加载失败」（格式要求，不是册问题；补上后通过）。
- 首页：单元「第一单元 试验用的假单元」、两课、1★ 0/2、第二课「未开放」均正常。
- 点「认识 1★」：进入出题页「第 1/2 题」，选项正常。
- **断点 1**：首页「继续学习」横幅没出现（学习库读到了，原因未查明；该横幅文案写死「人教版 · 九年级上册」，见下表）。
- **断点 2**：点「复习与提高」会读 `data/chemistry_unit_reviews.json`、`chemistry_appendix_instruments.json`，假册没有这两个文件，onTap 里 loadString 没有 catch（entry.dart:818-823），会抛未处理异常、界面无反应。
- **断点 3**：`ChemistryEdition.current` 全库只有定义处赋值，入口没有 edition/volume 参数；换册只能测试里手改静态量。
- 未走完：学习页逐屏、练、闯、考（我的点按脚本两次未稳定，按 3 次熔断前停手，未做结论）。考试见下。

## 三、写死清单（文件:行 → 应抽成 → 改动量）
| # | 位置 | 内容 | 应抽成 | 量 |
|---|---|---|---|---|
| 1 | content/chemistry_edition.dart:23-33 | 缺省册 rj/g9a、`current` 静态量，无人按 hub 设置 | `buildSubjectEntry` 加 `edition/volume`，入口设置并传给各加载器 | 小 |
| 2 | entry.dart:111-129 | 入口无版本册参数 | 同上（对照数学/语文/物理已有） | 小 |
| 3 | hub registry.dart（化学项） | 没配 `volumeEntry`、`editionsAsset` | 加这两项（共通范围，列给总监） | 小 |
| 4 | assets/ 下缺 `editions.json` | 契约要求；check_edition_contract.py 报「未迁移」 | 新增 editions.json（rj/g9a 已发布，g9b 草稿） | 小 |
| 5 | entry.dart:751 | `textbookLabel: '人教版 · 九年级上册'` | 取 editions.json 里版本名＋册名 | 小 |
| 6 | chemistry_edition.dart:27-28 | 契约检查脚本报 H2、H3、H5 | 缺省值读 editions.json | 小 |
| 7 | learn/learn_data.dart:160 | `learnUnitCount = 7`，只读 unit01～07 | 按 units.json 单元数循环 | 小（高中册单元数不同会漏） |
| 8 | content/unit_manifest.dart:~170、content/lessons.dart:`unit` | 单元号取 id 第 1～2 位数字，限两位 | 一般够用，注意高中册章节编码 | 小 |
| 9 | slices/sim_trial/sim_trial_page.dart:183,335 | 写死 `chemistry.g9.v1.u06.k011`、`u07.k004` | 用 `chemistryFullId()` 拼，或放目录数据 | 小 |
| 10 | entry.dart:560-570 | `def.page == 'sim-fuel'` 分支，只认九上两个模拟 | 玩法注册表（kind→页面） | 中 |
| 11 | entry.dart:~420-560 的 `switch(kind)`：basket、waterfilter、airstation、atommodel、sim… | 玩法入口按九上实践活动写成 | 同上；新册新玩法要新增页面 | 中～大 |
| 12 | slices/e2_h2o2_oxygen/e2_page.dart:20、e4_page.dart:21、e1/e3_question_loader | 文件名带 `unit2_e1…e4`，题组按「第二单元」写死 | 题组改读目录的 playFiles | 中 |
| 13 | content/unit1_*_loader、unit1_drop/match（u1_drop_select、u1_match、u1_safety） | 第一单元专用玩法与文件名 `unit1_drop.json`、`unit1_match.json` | 通用「下落选择」「配对」玩法，按目录取文件 | 中 |
| 14 | content/unit2～7_experiment_loader.dart | 每单元一个加载器 | 合并为按 playFiles 取文件的一个加载器 | 中 |
| 15 | slices/recipe/ 的 12 个台面（空气、铁丝、蜡烛、石蕊、质量守恒、甲烷等） | 课本具体实验台面，画面与规则在 Dart 里 | 新册要新写台面；只能「台面类型+参数」部分数据化 | 大（画面部分换册必须新写） |
| 16 | data/chemistry_catalog.json 的 playFiles、animations | 值是绝对路径 `assets/rj/g9a/…`，随册复制要逐条改 | 改相对本册根路径 | 小 |
| 17 | learn/film_manifest.json、explain_scripts.json | `edition: rj-g9a`，课 id `chemistry.g9.v1…`，film 绑课本课次；注释写「换版本两处同改」（另有 docs/data/chemistry-film-manifest.json） | 一处数据源，另一处生成 | 小 |
| 18 | pubspec.yaml:33-43 | 逐目录登记 `assets/rj/g9a/…` 共 11 行 | 新册新加一组；Flutter 不递归，子目录要逐条列 | 小（每册必改，非 lib） |
| 19 | scripts/web/check_learn_text_only.py:89,103；scripts/chemistry/{build_kp_map,check_kp_map,build_choice_inventory}.py；docs/data/chemistry-g9a-kp-map.json | 脚本路径写死 g9a | 脚本加册参数 | 中 |
| 20 | 测试 | test/ 209 个文件里 162 个引用 g9a 或 `chemistry.g9`；shared 测试 8 个、data-platform 3 个 Java 测试写死 `chemistry.g9.v1.u`（ChemistryKnowledgePointMappingTest:37） | 夹具函数、按目录遍历 | 大（量大但机械） |

## 四、其他项
- **进度键**：知识点 id 带前缀 `chemistry.g9.v1.`，现册沿用旧 id；新册用新前缀即可，不串数据。但本地进度存储与「学习进度」页没分册，换册后同一用户两册混在一个库（按 id 区分，不冲突，只是页面不按册过滤）。
- **考试与成长数据**：`assets/rj/exam/chemistry-g9a-u01-exam-items.json`（仅第 1 单元一份，且在 `rj/exam/` 不在册目录下，命名带 g9a）、`growth/exam-rules.json`（写明 rj、g9a）、rank-volume、codex-pages、theme-data。化学 lib 里**没有读它们的代码**，只有测试（growth_data_test、audit_u4_u7_c_in_106_test）读；shared 的 growth/spine 有读取类，但 hub 和化学没接。所以「考试」目前对化学是**只有数据、未接入运行**，换册谈不上；先要接入，再要求考试数据放册目录。
- **掌握闭环**：mastery 规则在 shared，按 kp id 工作，没有册写死；未发现阻碍。
- **新版页面**：首页、单元卡、课卡用共用组件，全读目录数据，换册可复用（实测首页正常）。
- **导航**：hub 的版本→年级→册导航（edition_nav.dart）读 editions.json，化学没有该文件所以选册层不会出现。
- 九下与高中的玩法复用：题库、学习页、复习、分类篮、碎片拼词、三合一、倒水分类（名称符号记忆类）可复用；配平、化合价搭建、粒子台、实验台面类按课本内容需要新数据，部分要新页面。

## 五、要补的改动清单（共用部分列给总监排，化学不自己动）
1. 化学：editions.json、入口加 edition/volume 并设置 `ChemistryEdition`（#1-6，小）。
2. 共通：hub registry 给化学加 `volumeEntry`、`editionsAsset`（#3）。
3. 化学：学习库按单元数循环（#7）、复习与附录文件缺失时容错（断点 2）、playFiles 相对路径（#16）。
4. 化学：玩法注册表与单元专用加载器合并（#10-14，中）。
5. 化学与共通：考试数据接入运行，并把 exam 文件移入册目录。
6. 脚本与测试：加册参数、夹具化（#19-20，大但机械）。

## 六、一册完整内容的数据清单（化学）与分工
| 数据 | 路径（册目录下） | 由谁做 |
|---|---|---|
| 目录：单元清单、课表、知识点（chemistry_units/catalog.json） | data/ | 循环生成，人工核对页码 |
| 题库（每单元三星各一组，带 safetyTip） | data/chemistry_unitN_questions.json | 循环生成，审核泳道核对 |
| 学习讲解（每课） | learn/unitNN.json | 循环生成 |
| 讲解文案与片清单 | learn/explain_scripts.json、film_manifest.json | 循环生成；片由私有库出 |
| 课内玩法数据（实验预测、搭建、排序、分类篮、碎片词、三合一） | data/ 若干 | 循环生成；新玩法类型先写页面（开发泳道） |
| 单元动画脚本 | data/animations/ | 循环生成 |
| 单元故事片、讲解片 | films 站点 | 私有库出，做片线程核对 |
| 插画（单元缩略图、课图、三合一图） | images/ | 私有库出，人工核对 |
| 复习与提高、附录仪器 | data/chemistry_unit_reviews.json、appendix_instruments.json | 循环生成 |
| 考试题与规则 | exam/、growth/exam-rules.json | 循环生成，接入后才有用 |
| 知识点对照表 | docs/data/chemistry-<册>-kp-map.json | 循环生成，人工核对（原文 PDF 只在 Lisa） |

## 七、建议样板册
化学下一册先做 **九年级下册**（`chemistry-g9b`，知识点清单与目录已在 #3076 草稿里）：题型接近九上（概念+实验+计算），可验证「只换数据」；高中必修第一册概念更抽象、玩法差异大，放后面。
