# MA-48 核查：apps/math 写死课本内容、版本、册别、单元或课名（Refs #3、#3514）

依据：决定 0082 第 9～12 条（真人 2026-12-17：以后要开发其他出版社版本，只换数据就能换版本、换册）。
范围：apps/math 的 lib、test、assets。本行只核查，不改代码；修复行由总监另排。
口径：S-54-a 契约（`docs/architecture/shared/textbook-edition-contract.md`）核查时尚未产出。本报告先按 WBS 里的口径核查：路径 `assets/<版本>/<册>/…`、版本→册→单元→课、代码不写死版本、册别、单元名与课本内容。S-54-a 合并后须按其最终路径与命名复核一遍。
目标布局（暂定，以 S-54-a 为准）：`assets/<版本>/<册>/catalog.json`（单元与课目录）、`items/`、`learn/`、`build/`。

## 一、总评
- 题目、学习数据、小游戏题库已是 JSON 数据，这是好基础。
- 但**定位这些数据的方式、单元与课的目录、单元与课的行为分支全在代码里**，且按「人教版三年级上册」一套写死。换版本或换册现在要改 9 个 lib 文件、重写 8 个以上的测试。
- 最重的三块：**A 单元清单、B 课表、C 按单元号分支**（合计占改动量约八成）。

## 二、清单（代码）

| # | 位置 | 写死的内容 | 应抽成 | 改动量 |
|---|---|---|---|---|
| A1 | `lib/units/unit_manifest.dart:72-165` `mathUnitManifest` | 7 个单元的标题、数据文件路径 `assets/data/math-g3-unitNN-*.json`、`entryText`（含「6 个知识点，30 题」等题量数字）、开场白、答对反馈、概念动画键、工具、开放等级 | `<版本>/<册>/catalog.json` 的 `units[]`；`entryText` 里的知识点数、题数由数据统计，不再手写 | 大（约 100 行转数据，加载器新增） |
| A2 | `unit_manifest.dart:72` 与 `:167-170` | 注释「三年级上册」；`mathUnitLabel` 只支持 1～9 且中文数字写死 | 标签格式放 catalog 的 `unitLabelStyle`，或通用中文数字函数；超过 9 单元的册现在会退化为「第 10 单元」 | 小 |
| A3 | `unit_manifest.dart:5-12,97-162` `ToolSpec`、工具 id `tool-u02-order` 等 | 工具编号和名称按单元写死 | catalog 的 `units[].tool` | 小（随 A1） |
| A4 | `lib/tools/tool_pages.dart:25-30` | `tool-u02-order` 等 6 个工具 id → 页面的映射 | 工具实现按「工具类型」注册（如 `order-pen`、`ruler`），catalog 引用类型；换册时同类工具可复用 | 中 |
| B1 | `lib/units/lesson_manifest.dart:32-165` `mathLessonManifest`（7 单元 40 课） | 每课的课名与知识点区间（`_r(1,2)`）、`extension` 标记 | catalog 的 `units[].lessons[]`（课名、kp 列表、是否拓展） | 大（约 130 行转数据） |
| B2 | `lesson_manifest.dart:23-26` | 知识点完整编号 `math.g3.v1.uNN.kNNN` 中的 `g3.v1` 由代码拼接 | 版本、册码从当前册上下文取（契约里的册码，如 g3a）；注意现有编号 `g3.v1` 里 `g3` 是年级、`v1` 是版本号，与契约的「版本码、册码」要对齐，须与共通确认是否改 id 规则 | 中（影响题 id 与进度键，见第四节风险） |
| B3 | `lesson_manifest.dart:170` `lessonGuideOpening` 及其内部的 40 条开场白 | 每课开场白按 (单元, 课) 写死 | catalog 的课条目 `opening` 字段 | 中 |
| B4 | `lib/units/lesson_pages.dart:309-313` | 学习数据课编号 `math.g3.v1.uNN.lNN` 拼接 | 同 B2，由当前册上下文拼 | 小 |
| C1 | `lib/entry.dart:327-340` `_readLessonSource` | `unitNo != 1`、`!= 3`、`!= 5`、`!= 6` 决定该单元有无「搭建、遮挡、长度、角度、分数」小游戏 | catalog 的 `units[].steps[]`（步骤类型与数据文件），代码按步骤类型取数据，不再判单元号 | 大（含 5 个步骤的取数改写） |
| C2 | `entry.dart:227,319,589-592` | `spec.unitNo != 1` 才播开岛动画；`unitNo == 1` 用特殊来源；入口把第 1 单元单列、其余 `> 1` 列表 | catalog 的 `units[].intro`（开岛动画键），入口统一遍历 | 中 |
| C3 | `lib/unit01/unit01_page.dart:343` | `spec.unitNo == 1` 分支 | 同 C2，改用 catalog 字段 | 小 |
| C4 | `lib/units/unit_challenge.dart:10` `challengeUnitNo = 1`，`lesson_pages.dart:247` | 「单元挑战」只在第 1 单元显示 | catalog 的 `units[].challenge`（学习数据里已有则读数据） | 小 |
| C5 | `lib/unit01/unit01_loader.dart:14-17`、`items_loader.dart`、`main.dart:2,22` | 文件名与类名带 `unit01`；`main.dart` 标题写死「第一单元 观察物体」；`unit01AssetPath` 固定取第 1 单元 | 加载器改为按 (版本, 册, 单元) 参数化；`main.dart` 作为本地调试入口，标题从 catalog 取 | 中（unit01 目录下除加载器外，判题与页面实质是通用「观察选择」题型，目录名需改为题型名） |
| D1 | `lib/build/*_page.dart`（build_page:17、occlusion_page:13、angle_page:13、fraction_page:13、length_page:13） | 5 个小游戏页各自写死 `assets/data/math-g3-unitNN-build-items.json` 路径常量 | 从 catalog 步骤条目读取路径，页面只接收数据来源 | 中 |
| D2 | `lib/build/*_judge.dart` 的 `_kpPattern`（5 处）、`lib/unit01/judge.dart:40` `knowledgePointPattern` | 正则 `^math\.g\d{1,2}\.v[12]\.uNN...` 重复 6 份，版本号只许 `v1`、`v2` | 共用一个校验函数；规则随契约的 id 规范（含其他出版社的版本码）放宽，由共通提供 | 小～中 |
| D3 | `lib/unlock/island1_intro.dart:23-32` | 注释和动画键以第 1 单元写死 | 动画键由 catalog 提供 | 小 |
| D4 | `lib/units/unit_concepts.dart` 全文（285 行） | 11 段概念动画的字幕、所属单元、触发知识点全部在代码里；`:113-119` 用题 id 正则解析单元与知识点 | `<版本>/<册>/concepts.json`（镜头字幕与触发知识点）；画面绘制仍留在代码里（按 `painter` 类型引用） | 大（字幕转数据；绘制按类型注册） |
| D5 | `lib/dragbuild/drag_build_puzzles.dart:4,10` | `_k = 'math.g3.v1.u01'`，`unit01BuildPuzzles` 拼图数据在代码里 | 转到 `build/` 数据文件 | 小～中 |
| D6 | `lib/build/block_scene.dart`（含「观察物体」等字样的位置） | 课本情境用语写在场景代码里 | 若仅是注释可不改；若是界面文案则转数据，改前逐条确认 | 小 |
| D7 | `lib/xp/xp_ledger.dart:11`、`unit_manifest.dart:72-74` 的开放等级 | 开岛等级是按「三上 7 个单元的经验总量」手算后写死（注释里有推导） | 改为由 catalog 的单元数量与题量按公式生成，或放配置；经验、等级规则属数学自管（决定 0022） | 中 |
| D9 | `lib/progress/math_progress.dart:57` 进度键 `scope: 'progress'`；`entry.dart` 中练习位置、已学记录的键 | 进度、位置、已学记录不分版本与册，换册会串数据（#3519 补充） | 键里加 `<版本>/<册>`，与 S-54-a「选一次记住」同步设计；兼容旧键（缺省视为人教版三上） | 中 |
| D8 | `lib/entry.dart:250` | 学习数据路径 `assets/learn/unit$no.json` | `<版本>/<册>/learn/unitNN.json`，由 catalog 提供 | 小 |

## 三、清单（资源与测试）

| # | 位置 | 问题 | 应抽成 | 改动量 |
|---|---|---|---|---|
| E1 | `assets/data/math-g3-unitNN-*.json`（19 个）、`assets/learn/unitNN.json`（7 个） | 版本与册编码在文件名里（`g3`），没有版本、册层级目录 | 迁到 `assets/<版本>/<册>/…`；题 id 前缀 `math.g3.v1.` 随 B2 的决定处理 | 中（搬文件与改路径，需同步 `pubspec.yaml` assets 声明与 hub 引用路径 `packages/lelexue_math/...`） |
| E2 | `pubspec.yaml` assets 列表 | 目录粒度需随布局调整 | 按 `assets/<版本>/<册>/` 声明 | 小 |
| E3 | `apps/hub` 对 `packageAssetPath`（`unit_manifest.dart:173`）的引用 | hub 取数学包资源时按完整路径 | 随 S-52-c 改读目录；数学侧仅保留路径拼接函数 | 小（在共通范围，需在 #3293 登记） |
| T1 | `test/lesson_manifest_test.dart:17`（「共 7 单元 40 课，按单元 3+7+6+8+5+6+5」）、`lesson_opening_test.dart:10-17`（40 课） | 测试里写死三上的单元数与课数 | 改为按 catalog 校验结构（每课有名、kp 不重叠、全覆盖），不断言具体数量；具体数量改由「三上」数据快照测试承担 | 中 |
| T2 | `apply_items_unit04_test.dart:23`（72）、`apply_items_unit07_test.dart:11,23`（78、13 个知识点各 6 题）等 `apply_items_unit0N_test.dart`、`learn_units_data_test.dart`、`learn_unit01_data_test.dart` | 按单元号一个文件一份，断言具体题数与知识点 | 合并为一个按 catalog 遍历的数据校验测试；题数、知识点数以 catalog 为准 | 中（8 个以上文件可合并为 1～2 个） |
| T3 | `unit_manifest_test.dart`、`tool_unlock_test.dart:9`（「第 1 单元无工具；第 2–7 单元各一件」）、`unit_challenge_test.dart`、`unit01_*_test.dart`（含 `unit01_scripted_playtest_test.dart`、`unit_progression_playtest_test.dart`） | 断言写死三上具体内容、单元号与顺序 | 数据驱动的通用断言 + 少量「三上」快照；试玩脚本参数化为 (版本, 册, 单元) | 中～大 |
| T4 | 其余 `test/` 里引用 `math.g3`、`unitSpecFor(`、`mathLessonManifest` 的文件（共 50 个测试文件中约一半） | 测试夹具直接用三上的题 id 与单元号 | 夹具函数 `testCatalog()` 统一提供，测试不再拼 id | 中 |

## 四、风险与待共通确认
1. **题 id 与进度键**：现有 id 为 `math.g3.v1.uNN.kNNN`，同步到进度存储后用作键。换册、换版本需要新增版本码或册码，id 规则要由共通在 S-54-a 里统一，**数学不自行改规则**。已有用户进度须保持可读（迁移或兼容读取）。
2. **概念动画的绘制代码**无法完全数据化，只能做到「字幕与触发点进数据、绘制按类型注册」。别的版本的同类知识点可复用，新题型仍需写代码，属正常边界，契约应写明。
3. **小游戏题型**（搭建、遮挡、长度、角度、分数）本身是题型代码。换版本只换数据的前提是新版本用这些题型；新题型要新增代码。契约应写明「题型代码」与「课本数据」的边界。
4. 本核查未覆盖 `apps/hub` 与 `packages/shared` 里可能存在的数学相关写死项，那属共通范围。

## 五、建议的修复排期（供总监另排，数学不自行排期）
1. **R1 目录数据化（先做）**：新增 catalog 加载器与数据格式；把 A1～A3、B1、B3、B4 转为数据，保持现有行为不变，现有测试照常通过。依赖：S-54-a。改动量：大。
2. **R2 步骤与分支数据化**：C1～C4、D1、D8，去掉所有 `unitNo == N` 分支。依赖 R1。改动量：大。
3. **R3 资源搬迁与路径**：E1～E3，配合 hub 的 S-52-c。依赖 R1、S-54-a。改动量：中。
4. **R4 概念动画与拼图数据化**：D4、D5。依赖 R1。改动量：大，可与 R2 并行。
5. **R5 id 规则与校验统一**：B2、D2、D7、D9（进度键分册）。依赖共通对 id 规则的确认。改动量：中。
6. **R6 测试改造**：T1～T4，各修复行完成时同步改，不单独成行（避免长期两套）。
7. **R7 验证行**：造一份「第二册（如四上）占位 catalog」，只加数据就能进入单元页，作为「只换数据」的验收。

## 六、结论
apps/math 的**内容数据已分离，但目录、课表和单元行为分支未分离**，现状下换册或换版本需改约 9 个源文件与大批测试。共 29 项写死问题（代码 A1～D9 共 22 项，资源 E1～E3 共 3 项，测试 T1～T4 共 4 项，其中 E3 在共通范围）。建议按第五节分 R1～R5 共 5 个修复行（R6 随各行、R7 为验收），先等 S-54-a 契约。
