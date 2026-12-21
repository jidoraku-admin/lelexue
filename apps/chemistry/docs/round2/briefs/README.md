# 化学第二轮重做要求页（C-IN-33）

【开发｜化学｜#3437】2026-12-21。依据 `apps/chemistry/docs/round2/assessment.md` §5 重做清单 C-R1–C-R8 与 `docs/planning/round2-play-and-explain-2026-12-21.md` §3–4。每个重做项一页，交私有库（jidoraku02/Lisa）写程序初稿；初稿只放 `apps/chemistry/`，学生数据不进模型。

| 页 | 重做项 | 顺序 |
| --- | --- | --- |
| [r04-build-run-feedback.md](r04-build-run-feedback.md) | C-R4 搭建加「试运行」反馈 | **试点，先做** |
| [r01-sort-basket.md](r01-sort-basket.md) | C-R1 分类篮（替换下落抢答） | 并行 |
| [r02-lab-bench.md](r02-lab-bench.md) | C-R2 实验台 | 并行 |
| [r05-step-bench.md](r05-step-bench.md) | C-R5 排序改步骤执行 | 依赖 C-R2 的实验台模板 |
| [r03-phenomenon-play.md](r03-phenomenon-play.md) | C-R3 现象播放 | 并行 |
| [r06-spot-error.md](r06-spot-error.md) | C-R6 查错热点 | 并行 |
| [r07-variable-dial.md](r07-variable-dial.md) | C-R7 可调参数观察 | 并行 |
| [r08-particle-bench.md](r08-particle-bench.md) | C-R8 粒子/配平台 | 并行，建议拆实现行 |
| [explain-videos.md](explain-videos.md) | 讲解短片与操作演示方向 | 私有库出片 |

## 通用要求（各页共用）

### A. 样板（现有代码，签名已核对）
- 数据与适配：`lib/content/build_loader.dart`——`BuildQuestion{id, knowledgePointId, level, title, safety, slots, parts, solution, ordered, critical, lockCorrect, shuffleSeed, explain, criticalTip}`、`toConfig({required AnswerReporter onAnswer, BuildResultReporter? onResult}) → DragBuildConfig`、`parseBuildQuestions(String raw) → List<BuildQuestion>`（不合法抛 `FormatException`）。
- 页面：`lib/slices/f01_build/build_page.dart`——`BuildPage({required ChemistryScoring scoring, required BuildQuestion question})`；`initState` 里 `DragBuildEngine()..start(question.toConfig(...))`，首次提交（`r.attempt == 1`）调 `scoring.recordAnswer(...)`，重试只给反馈；用 `LessonScaffold`、`FeedbackSheet.correct/explain`、`LxButton.primary`。
- 其他现有页面：`lib/slices/f02_sort/sort_page.dart`（`SortPage({scoring, question})`）、`lib/slices/experiment/prediction_page.dart`（`PredictionPage({required PredictionExperiment experiment, onAnswered})`）。
- 数据模型：`lib/content/experiment_models.dart`——`PredictionExperiment`、`VariableControlExperiment{id, safety, factors, varied, expectedResult, explain}`、`SpotErrorExperiment{id, safety, hotspots}`、`Hotspot{id, label, isError, explain}`、`MatchExperiment`、`ExperimentSet`。
- 测试样板：`test/f01_build_test.dart`、`test/unit4_build_test.dart`（读 `assets/rj/g9a/data/*.json`，用引擎 `place`/`submit` 校验）。
- 每个新页须有：判定与数据（纯 Dart）、页面、两份测试。

### B. 共通接口（只调用，不改 `packages/shared`）
- `package:shared/game_kit/game_kit.dart`：`DragBuildConfig({onAnswer, onResult, id, slots, parts, layout, solution, judge, ordered, checkMode, critical, lockCorrect, allowHints, shuffleSeed})`、`DragSlot({id, acceptsKind, x, y, w, h, row, col})`、`DragPart({id, kind, label, hint, reusable})`、`BuildResult({attempt, perSlot, wrongCritical, completed})`、`Placements`。
- `package:shared/game_kit/engines.dart`：`DragBuildEngine`（`start(config)`、`place(slotId, partId)`、`submit() → BuildResult`、`placements`、`tray`、`attempt`、`completed`、`canUndo`）、`DragBuildView(engine:, onSubmitted:)`。
- `package:shared/widgets/widgets.dart`：`LessonScaffold`、`LxButton.primary/secondary`、`FeedbackSheet.correct/explain`、`LxColors`。
- 掌握度：`ChemistryScoring.recordAnswer({knowledgePointId, level, correct, answeredAt, newContext, questionId})`（`lib/scoring/chemistry_scoring.dart`，2★ 必传 `questionId`）。
- 需要共通尚未提供的能力（如分类篮通用组件、状态机引擎、徽章展示）：**先在 #4255 提需求**，共通回复接口后再开工；初稿不得改 `packages/shared`。共通暂无时，在化学目录内写本科适配层，并在 PR 描述标明可上移。

### C. 题库与只换数据（决定 0022、0082）
- 题型沿用共通题目模型；新增玩法＝新增模板加数据字段；数据放 `assets/rj/g9a/data/`，路径走 `chemistryAssetPath(...)`。
- **新课只填数据**：代码里不得写死任何一课的题面、实验名、课号；评审口径是「新增一课只改 JSON 即可上线」。专用代码若保留，须在页内写明专用理由。

### D. 安全（决定 0043）
仅作教材实验示意，不示危险操作与危险画面；`safety` 非空的题先读安全提示再开始；页面底部保留「仅作教材实验示意，不在家操作」。一氧化碳等毒性只做示意。

### E. 视觉 v2
按钮用 `LxButton`，外框与反馈用共通组件，颜色只用 `LxColors` 令牌，页面不写色值。

### F. 不累七条（0081，每页逐条满足）
1. 一组约 5 分钟（数据里 `groupSize`，默认 5 步或 5 题）。
2. 不计时、无倒计时条（C-R1 须去掉下落催促感）。
3. 不催：无「快点」提示，不因停顿弹窗。
4. 不比：无排名、无与他人比较。
5. 答错不扣分、不掉星；反馈只说「再试试」并给「回去温习哪一式」入口。
6. 不断签，不惩罚不来。
7. 每组结束给休息提示，可随时退出，进度保存。

### G. 必须带的单元测试（每页都要）
1. 判定：正确做法判对；过多、过少、空、非法部件判错；顺序无关的玩法验证换顺序也对。
2. 数据：asset JSON 能被 `parseXxx` 解析；id 不重复；每题可解；非法数据抛 `FormatException`。
3. 页面：能进入；做对后出现正向反馈与下一步；做错只出「再试试」方向提示，不泄露答案；一组做完出休息提示。
4. 不累：页面树里没有倒计时、排名组件。
5. 只换数据：用另一课的 fixture JSON 喂页面，同一份代码跑通。
6. 安全：`safety` 非空的题须先显示安全提示。

### H. 来源与许可
本批只借玩法类型，不引入具体开源项目代码，不照搬商业游戏的名字、角色、美术、关卡。若初稿想引入第三方代码或素材：须核对许可证为 MIT／Apache-2.0／BSD，保留署名，并登记 `docs/third-party.md`（该文件目前不存在，且不在化学负责目录，须先在 #4255 留痕）；非商用许可一律不用。

### I. 交付与回写
- PR 附 `apps/chemistry` 下 `flutter analyze` 与 `flutter test` 完整输出与 head sha，并回写对应 WBS 行状态。
- 初稿质量与返工量：PR 描述写返工点，由总监汇总进 `docs/planning/round2-pilot-report.md`。试点先做 C-R4，返工少再批量。
- 成长主线只在各页末节写字段与事件名，**不实现**，等共通规则表格式定后另排；经验、等级、解锁规则由化学自行负责（决定 0027），徽章、积分展示向共通提需求。

### J. 各页固定小节
①玩法规则与动手怎么学会 ②文件结构与类名 ③状态管理 ④共通组件与题库接口签名 ⑤数据字段 ⑥样板 ⑦本页专属测试 ⑧成长主线。
