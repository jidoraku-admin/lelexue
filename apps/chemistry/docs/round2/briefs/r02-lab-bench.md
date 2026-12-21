# C-R2 实验台

【开发｜化学｜#3437】范围：u01.l2 的 match、recipe、safety，并扩到 u02.a1、u04.a2。模板「实验台」新增（含状态机）。通用要求见 [README.md](README.md)。玩法类型：拖拽拼装／操作台。

## ①玩法规则与动手怎么学会
- 画面：一张实验台，左侧仪器架（酒精灯、试管、烧杯等），台面有「操作」按钮（点燃、倾倒、加热、盖灯帽）。学生取一件仪器、选一个操作，台面出现对应状态。
- 每步先「取仪器」再「做操作」：做对进入下一步；做错画面示意后果（示意，不示危险操作，0043），给「应该怎样」提示，可撤销重做。
- 动手学会：认识仪器与规范操作靠亲手一步步做，而不是在选项里挑。

## ②文件结构与类名
- `lib/content/lab_bench_model.dart`：`LabStep{apparatus, action, resultState, errorHint}`、`LabBenchQuestion{id, knowledgePointId, title, safety, apparatusList, steps, groupSize, explain}`；`LabBenchMachine`（纯 Dart 状态机：`current`、`tryStep(apparatus, action) → StepOutcome{ok, state, hint}`、`finished`、`undo()`）；`parseLabBenchQuestions(String)`（校验 `steps` 非空、`apparatus ∈ apparatusList`；不合法抛 `FormatException`）。
- `lib/slices/lab_bench/lab_bench_page.dart`：`LabBenchPage({required ChemistryScoring scoring, required LabBenchQuestion question})`、`BenchStage`（按 `resultState` 绘制台面）。
- `assets/rj/g9a/data/chemistry_lab_bench.json`；旧 `unit1_match.json`、`recipes.json` 作迁移来源。
- 测试：`test/lab_bench_machine_test.dart`、`test/lab_bench_page_test.dart`。

## ③状态管理
状态机为纯 Dart 类，页面 `StatefulWidget` 持有一个 `LabBenchMachine`；不用全局状态；完成全部步骤时计一次掌握度（首次完整通过为正确，沿用「首次提交计分」）。

## ④接口
共通同 README §B；拖拽优先用 `DragBuildEngine`（槽位=台面位置），不足先向 #4255 提需求。题库：配对题、操作顺序题（`u01.k002`）。

## ⑤数据字段（新课只填）
`steps[{apparatus, action, resultState, errorHint}]`、`apparatusList[]`、`groupSize`、`safety`。

## ⑥样板
`lib/slices/f01_build/build_page.dart`（页面骨架）、`lib/content/recipe_data.dart`（步骤数据的现有写法）。

## ⑦专属测试
- 状态机：正确序列走完 `finished`；错误操作 `ok=false` 且状态不前进；`undo` 回到上一步；非法 `apparatus` 抛错。
- 数据：id 唯一；每题步骤可走通；非法数据抛 `FormatException`。
- 页面：做错出 `errorHint` 且不出危险画面；做完一组出休息提示。
- 只换数据：用 u04.a2 的 fixture 喂同一页面。

## ⑧成长主线（不实现）
产出：「实验员」徽章；读取：学完仪器课解锁后续实验台。事件名 `chemistry.bench.step_ok`。
