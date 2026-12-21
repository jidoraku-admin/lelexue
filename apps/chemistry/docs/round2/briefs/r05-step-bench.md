# C-R5 排序改步骤执行

【开发｜化学｜#3437】范围：排序 S1-1、S2-1、S2-2、S4-1、S4-2、S4-3、S6-1、S7-1（8 题）。模板：复用 C-R2「实验台」，**依赖 C-R2 的 `LabBenchMachine` 与 `BenchStage`**。通用要求见 [README.md](README.md)。玩法类型：流程步骤执行。

## ①玩法规则与动手怎么学会
- 原来把步骤文字拖成顺序；现改为每一步在实验台上执行，上一步完成下一步才解锁。顺序错时画面示意后果（如先熄灯再撤导管，水倒吸，示意动画，不示危险操作，0043），并提示「想想这一步前面该做什么」。
- 动手学会：顺序的道理从后果里看到，而不是背口诀。

## ②文件结构与类名
- `lib/content/step_flow_adapter.dart`：`sortToLabBench(SortQuestion, StepFlowSpec) → LabBenchQuestion`；`StepFlowSpec{steps:[{action, state, consequence}]}`；`parseStepFlowSpecs(String)`（不合法抛 `FormatException`）。
- 页面直接复用 `LabBenchPage`，不另写页面；`SortPage` 保留作回退。
- `assets/rj/g9a/data/chemistry_step_flow.json`（按 sort id 索引，不改原 sort 数据）。
- 测试：`test/step_flow_adapter_test.dart`。

## ③状态管理
同 C-R2（`LabBenchMachine`）。

## ④接口
共通同 README §B；题库：排序题（`itemType=sort`，`lib/content/sort_loader.dart`）。

## ⑤数据字段（新课只填）
`steps[{action, state, consequence}]`；原排序题的 `knowledgePointId`、`level` 沿用。

## ⑥样板
C-R2 页面；排序数据读取参照 `lib/slices/f02_sort/sort_page.dart`。

## ⑦专属测试
- 8 题全部有 spec 且步数一致；正确顺序走完；打乱顺序每一步出 `consequence`。
- `consequence` 文案无危险操作细节、无剂量。
- 适配后的题 `knowledgePointId` 与原排序题一致。

## ⑧成长主线（不实现）
产出：「流程达人」；读取：同 C-R2。事件名 `chemistry.flow.step_ok`。
