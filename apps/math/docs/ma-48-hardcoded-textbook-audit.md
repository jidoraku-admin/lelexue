# MA-48 核查：apps/math 写死的课本内容与版本册别（#3514）

依据：决定 0082 第 9～12 条；WBS MA-48。S-54-a 契约文档（docs/architecture/shared/textbook-edition-contract.md）尚未合并，本报告按 WBS 中 S-54-a 第③点口径（代码不得写死版本、册别、单元名与课本内容）核查，契约合并后如口径有出入，由总监另排对齐行。**本行只核查，不改代码。**

目标形态：数据按「版本→册→单元→课」组织，路径 `assets/<版本>/<册>/…`；换版本、换册只换数据。当前只有「人教版三年级上册」一套，且在代码里隐含为唯一一套。

改动量：小＝1 个文件内改几行；中＝2～4 个文件或需要新数据文件；大＝多文件加数据迁移和测试重写。

## 一、代码（lib）

| # | 位置 | 写死内容 | 应抽成 | 改动量 |
|---|---|---|---|---|
| 1 | lib/units/unit_manifest.dart `mathUnitManifest`（7 条 UnitSpec） | 单元号、单元名、入口文案里的「第N单元 … N 个知识点 N 题」、向导开场白、答对反馈、工具名、概念动画键、数据文件路径、开岛等级，全是 Dart 常量 | `assets/<版本>/<册>/catalog.json`（单元目录）；Dart 只留解析器。入口文案的知识点数与题数由数据计算，不再手写 | 大 |
| 2 | lib/units/lesson_manifest.dart `mathLessonManifest`（40 课）、`_lessonOpenings` | 课名、课内知识点区间、拓展课标记、每课开场白 | 同一目录文件的 `lessons[]` 段（课名、kps、extension、opening） | 大 |
| 3 | lesson_manifest.dart:5、:25；lesson_pages.dart:309-313 `learnLessonId`；unit_concepts.dart:113 `_itemIdRe`；mastery_tracker.dart:43 与 unit01/judge.dart `isValidKnowledgePointId` 提示 | 知识点前缀 `math.g3.v1.u`：年级、册码写死在字符串拼接里 | 目录数据提供版本码＋册码前缀，拼接统一取当前册上下文；`_itemIdRe` 按册前缀解析 | 中 |
| 4 | unit_manifest.dart:168 `mathUnitLabel` | 「第一单元」叫法与 9 个单元上限 | 目录数据带单元显示名，去掉上限 | 小 |
| 5 | entry.dart:246-252 `_readLearnSource` | 路径 `assets/learn/unit$no.json` | 目录的 `learnFile` 字段，路径带 `<版本>/<册>` | 小 |
| 6 | entry.dart:311-343 `_readLessonSource` | `unitNo != 1 / 3 / 5 / 6` 决定哪个单元有哪种步骤（build、occlusion、length、angle、fraction） | 单元目录写 `steps: {类型: 文件路径}`，代码按键读取，不按单元号分支 | 中 |
| 7 | entry.dart:227 `spec.unitNo != 1`（第一岛开场动画）；:587-592 菜单把第 1 单元单列、其余 `unitNo > 1` | 第 1 单元特殊待遇 | 目录 `intro` 字段；菜单统一按目录遍历 | 中 |
| 8 | unit01/unit01_page.dart:152、:343 `unitNo == 1` | 「观察物体」动画与文案只对第 1 单元 | 单元目录的动画开关字段 | 小 |
| 9 | units/unit_challenge.dart:10 `challengeUnitNo = 1` | 单元挑战只给第 1 单元 | 目录 `challenge: true` 字段 | 小 |
| 10 | units/unit_concepts.dart `unitConcepts`（11 段）的单元号、知识点集合、字幕 | 概念动画与单元、知识点的绑定和字幕文案 | 目录 `concepts[]`（key、kps、captions）；动画绘制代码属引擎，留在代码里 | 中 |
| 11 | build/*_page.dart（build、occlusion、angle、fraction、length）里的 `assets/data/math-g3-unitNN-*-items.json` 常量；unit01/unit01_loader.dart:14 `unitSpecFor(1)` | 数据文件路径写死在页面里，文件名含 g3 与单元号 | 改由 `UnitSpec.steps` 传入，文件移到 `assets/<版本>/<册>/` | 中 |
| 12 | dragbuild/drag_build_puzzles.dart:4 `_k = 'math.g3.v1.u01'` 及整份拼搭谜题 | 第 1 单元谜题与知识点编号写在代码里 | 谜题数据 JSON，编号取目录前缀 | 中 |
| 13 | unlock/island_unlock.dart `mathIslands`、tool_unlock.dart | 来自 manifest，间接依赖第 1 项 | 随第 1 项，无额外改动 | 小 |
| 14 | unlock/island1_intro.dart:15 `island1IntroCaption = '观察物体'`；main.dart:22 标题「第一单元 观察物体」；build/block_scene.dart 文案 | 单元名写在字符串里 | 取目录单元名；main.dart 是调试入口，可删或改读目录 | 小 |
| 15 | pubspec.yaml:26-27 `assets/data/`、`assets/learn/` | 目录结构只支持一册 | 改为 `assets/<版本>/<册>/` 逐册声明；注意按册拆分资源体积 | 小 |
| 16 | progress/math_progress.dart:57 进度键 `scope: 'progress'`；entry.dart 中练习位置、已学记录的键 | 进度、位置、已学记录不分版本与册，换册会串数据 | 键里加 `<版本>/<册>`，与 S-54-a「选一次记住」同步设计；兼容旧键（缺省为人教版三上） | 中 |

## 二、数据资源

| # | 位置 | 问题 | 应抽成 | 改动量 |
|---|---|---|---|---|
| 17 | assets/data/math-g3-unit0N-*.json（19 个）、assets/learn/unit0N.json（7 个） | 文件名含年级与单元；题 id 含 `math.g3.v1.uNN` | 迁到 `assets/<版本>/<册>/`；题 id 前缀是否改写由共通 S-54-a 定，建议首册保持原 id，避免打乱已存进度 | 中 |
| 18 | assets/images/shishi | 向导形象，与版本无关 | 无需改动 | 无 |

## 三、测试

约 54 个测试文件含 `math-g3`、`math.g3`、`unitNo`、「第N单元」或写死数量：

- lesson_manifest_test.dart:18、lesson_manifest_min_items_test.dart:28、lesson_opening_test.dart:17：断言课表正好 40 课。
- unit_manifest_test、unit_concepts_test、guide_copy_test、island_entry_test、unlock_all_test：断言 7 个单元、单元名、入口文案。
- apply_items_test、apply_items_unitNN_test（01、03～07）、items_loader_test、question_mapping_test、learn_*_data_test：直接读 `assets/data/math-g3-…`，路径写死。
- length_test、angle_*_test、build_*_test、fraction_judge_test、occlusion_page_test、drag_build_math_test：按第 1/3/5/6 单元写死的数据文件。
- unit01_*、island1_intro*：第 1 单元专用，与内容耦合。

应抽成：测试遍历目录数据（目录里有几课断言几课，不写 40）；数据路径由目录或测试夹具给出；保留一份契约检查测试：任一册的目录与数据文件、知识点前缀、课表与题目覆盖关系自洽。改动量：大（多为机械替换，约 25～30 个文件需改）。

## 四、建议修复顺序（供总监另排行，本行不排）

1. 先定目录数据格式（与 S-54-a 对齐），写解析器与契约测试；
2. 把第 1、2 项迁入目录，旧常量删除；
3. 第 3、5、6、7、8、9、11、12、16 项去掉按单元号的分支与路径常量；
4. 数据文件迁移与测试改写（第 17 项与第三节）；
5. 用一份最小的另一册样例数据验证「只换数据即可换册」。

整体估计：大，约 5～8 人日，可拆为 3～4 个并行行（目录与解析器；步骤与路径；进度键；测试与数据迁移）。

## 五、无需改

视视向导形象、经验与等级规则、概念动画绘制代码、判题逻辑、掌握事件上报，属玩法与引擎，不随教材版本变。
