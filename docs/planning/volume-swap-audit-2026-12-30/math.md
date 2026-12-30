<!-- 附录：math 分报告，生成于 2026-12-30，基于 main e44163d85；试验代码在云端临时工作树，未提交 -->
# 数学：能否直接导入「下一册」（核查 + 本地实测，2026-12-30，基于 main e44163d85）

## 一、结论
**补几处就能换**（偏轻）。目录、题、学习屏、进度键已数据化；假册 `pep/g3b`（1 单元 2 课）在本地能「载入目录、学、练到结算」，不改任何 .dart。但「用户在 App 里选册」「讲解片清单」「考试」「概念动画与演示内容」几处换册仍要改代码。

| 层面 | 结论 |
| --- | --- |
| 目录（单元、课、开场白、开放等级、故事片） | 能直接换（catalog.json） |
| 题库、学习屏、小游戏题数据、进度键、开岛等级 | 能直接换（同题型前提下） |
| hub 选册 → 数学入口 | 补几处：入口不接收 edition/volume（A1） |
| 讲解片/讲解清单路径 | 补几处（写死 g3a，A2） |
| 概念动画、学习演示帧、6 个小工具 | 新册有新内容就要写代码 |
| 考试 | 数学 App 里没有考试接入，只有 growth/exam-rules.json 数据（A5） |
| 新题型 | 要新写题型代码，属正常边界 |

## 二、仍写死本册的清单
| # | 位置 | 写死内容 | 应抽成 | 量 |
| --- | --- | --- | --- | --- |
| A1 | lib/entry.dart:67-87 buildSubjectEntry；entry.dart:99-102；hub/lib/registry.dart:160-166 | 入口无 edition/volume 参数，loadMathCatalog 总取默认册；数学在 hub 只登记 editionsAsset，没有 volumeEntry，选册界面能显示但选择被丢掉，始终进默认册 | 入口加可选 edition/volume 传给 loadMathCatalog；registry 加 volumeEntry（语文、物理已有） | 小 |
| A2 | lib/units/film_manifest.dart:5；lib/learn/learn_page.dart:38 | film_manifest.json、explain_manifest.json 路径固定 assets/pep/g3a/learn/，新册讲解片读不到（静默不显示） | 由 MathCatalog.assetBase 拼 | 小 |
| A3 | lib/catalog/math_catalog.dart:261 loadMathCatalog | 全局单例，已装则直接返回，换册必须 force:true；只传 volume 不传 edition 会静默回落默认册（实测踩到） | edition 缺省沿用默认版本；换册由入口重装 | 小 |
| A4 | lib/entry.dart:339-346,781-793,833-850 | 第 1 单元特殊：unitNo!=1 才判解锁、unitNo==1 单独入口卡（Key math-unit01）、unitSpecFor(1)! 册里没有第 1 单元会崩、第 1 单元题走 loadUnit01Source | 统一遍历；首单元免解锁读 catalog unlockLevel；改取 first | 中 |
| A5 | assets/pep/g3a/growth/exam-rules.json | apps/math/lib 与 hub 里没有任何读取者（package:shared/exam 目前无 app 引用）；数据里 override 写死 u01~u07 | 先接入考试页，再按册读规则；override 按 catalog 生成 | 大（接入）/小（换册） |
| A6 | lib/progress/progress_scope.dart:9-10 | 旧键兜底 pep/g3a（设计如此，只让升级前进度回落三上） | 保留，不算缺陷 | 无 |
| A7 | lib/learn/demo_frames_data.dart:84-536 | demoFramesByLesson 以 'math.g3.v1.u04.l01' 等 14 课 id 为键，帧画法在代码里 | 帧数据进 <册>/learn/demo_frames.json（无演示时有兜底） | 中 |
| A8 | lib/unit01/concept_animation.dart:25-31,44-,210-；lib/units/unit_concepts.dart | 5 个动画画法按 ConceptKind 枚举写死（含 u02Order 等带单元号名）；其余 6 个由 concepts.json 字幕+触发点驱动 | 新册概念可只换字幕复用同类画法；新画法要写代码 | 中 |
| A9 | lib/tools/tool_pages.dart:30-35 | 6 个工具 id→页面，id 带单元号（tool-u02-order 等） | catalog 里用工具类型，换册同类复用 | 小～中 |
| A10 | lib/units/final_map.dart、assets/pep/g3a/data/math-g3-unit07-map.json | 期末闯关地图候选按「前六单元玩法」PlayKind 7 种写死 | 候选由本册 stepFiles 生成 | 中 |
| A11 | lib/build/*_judge.dart、*_page.dart，lib/unit01/judge.dart | 题型本身（搭建、遮挡、长度、角度、分数、竖式、拼十位等约 15 种页）是代码；新册若不用这些题型就要新写 | 契约写明「题型代码 vs 课本数据」边界 | 视册 |
| A12 | kpPrefix math.g3.v1；lib/catalog/kp_id.dart 正则 g\d{1,2}.v\d{1,2} | 知识点 id 无出版社/版本码，只有年级与册序：同年级同册的另一出版社 id 会撞车（进度同步、掌握上报按此 id） | 共通在 S-54-a 定带版本码的 id 规则，数学不自行改 | 中（跨科） |
| A13 | test/ 225 个文件中 163 个引用 pep/g3a 或 math.g3 或具体题数（「7 单元 40 课」「74 题」）；test/lesson_nav.dart:36-41 只对 g3a/learn/ 置空 | 夹具与断言写死三上 | 数据快照限三上，通用测试按 catalog 遍历 | 大（量大、风险低） |
| A14 | lib/xp/xp_ledger.dart:11 xpPerLevel=30；catalog unlockLevel | 开岛等级是数据（好），但按三上经验总量手算，新册单元数不同要重标定 | 公式生成或每册校准 | 小 |

## 三、契约脚本与数据不一致
scripts/web/check_edition_contract.py 对数学报「单元码不合规或重复 ''」「课码…」（g3a 约 40+ 条，我加的假册同样报）。原因：契约 1.4 要求单元/课用 code:"u01"/"l01"，数学 catalog 用整数 no，脚本读 code 得空串。数据字面不合契约，但数学代码、进度键、题 id 全按 no 运行，无功能问题。建议修脚本接受 no（并在契约 1.4 注明），不改数学数据。另：数学 catalog 无契约要求的 files 声明（用 dataFile/learnFile/stepFiles/conceptsFile）；pubspec.yaml 仍要为每册手动加 4 行目录登记。

## 四、实测（本地，试验代码不提交）
环境：Flutter 3.50.4（/tmp/flutter），工作树 /tmp/wt-math，apps/math。
假册（全自编，不含教材原文）assets/pep/g3b/：catalog.json（pep/g3b、kpPrefix math.g3.v2、1 单元 2 课）、data/math-g3b-unit01-items.json（12 道「a+b=？」选择题，2 个知识点）、learn/unit01.json（2 课，复制自三上一课学习屏）、art/ 两个 svg；editions.json 增 g3b 下册 published；pubspec.yaml 增 4 行。试验测试文件 test/zz_g3b_trial_test.dart（未提交）。
| 步骤 | 结果 |
| --- | --- |
| loadMathCatalog(edition:'pep', volume:'g3b', force:true) | 通过；只传 volume 不传 edition 静默回落 g3a（A3） |
| 单元页、进第 1 单元、点课 | 通过 |
| 学：不注入 loadAsset，走真实资源包 | 通过，lesson-step-learn 出现并进入 learn-screen（须 pubspec 登记新目录） |
| 练：整课答完到 summary | 通过（测试入口 mathEntryForTest） |
| 用 hub 的 buildSubjectEntry 选 g3b | 不能：无参数（A1） |
| 闯（单元挑战） | 假册无 challenge 数据，未验证；hasChallenge 由 catalog 驱动，预计可行 |
| 考 | 无法验证：数学无考试接入（A5） |
| 讲解片清单 | g3b 读不到自己的清单（A2） |
| 既有测试 | catalog_*、hub_asset_paths、lesson/unit_manifest 等 34 项加假册后仍全过 |
失败次数：1 次编译错（少 import）、1 次断言（edition 缺省回落），均已解决，未触发熔断。

## 五、要补的改动清单
数学自己可做：A1 入口参数、A2 清单路径、A3 加载器、A4 第 1 单元特殊、A9 工具类型化、A7/A8 演示与动画数据化、A10 闯关地图、A13 测试改造、A14 经验标定。
需共通/hub（范围外，列给总监）：hub/lib/registry.dart 给数学加 volumeEntry；A5 考试接入（shared/exam 无人使用）；A12 id 加版本码；check_edition_contract.py 接受 no；check_hub_assets.py 是否认新册目录。

## 六、一册完整内容要准备的数据（以三上为参照：7 单元 40 课）
| 数据 | 三上规模/文件 | 谁做 |
| --- | --- | --- |
| 目录与知识点（单元、课名、kps、开场白、目标、开放等级、故事片） | catalog.json | 循环生成，人工核对页码（教材 PDF 在 Lisa） |
| 题库（基础、应用、各小游戏） | data/*.json 约 38 个文件，约 500 题 | 循环生成（可用私有库出题），审核泳道抽检，难度人工核对 |
| 学习屏 | learn/unitNN.json ×7 | 循环生成 + 审核 |
| 概念动画字幕/触发点 | concepts.json（11 条） | 循环生成；新画法要开发 |
| 演示帧 | demo_frames_data.dart 14 课 | 目前要写代码（A7 后改数据） |
| 讲解片/故事片 + 清单 + 配音 | film_manifest.json、explain_manifest.json、单元故事片 mp4 | 私有库出片，自查定稿（0095） |
| 插画 | art/ 单元图、学科图 | 私有库/循环，需审 |
| 成长（奖励、考试规则、主题） | growth/*.json | 循环生成；考试需 A5 |
| 小工具 | 6 个 | 开发泳道 |
| 单元考试题 | 数学暂无考试题文件 | 接入后循环生成 |

## 七、建议样板册
先做人教版数学三年级下册（pep/g3b）：同学段、题型多可复用现有玩法（口算、面积、年月日、小数初步用选择/表达式/测量/分数玩法），新题型少，最能验证「只换数据」。不建议先选初中册（代数、几何新题型多）。
