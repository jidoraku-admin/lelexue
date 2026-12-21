# C-R7 可调参数观察

【开发｜化学｜#3437】范围：`variableControls`（U7-X7-1-a/b）与 `matches` 两项（U4-X4-3-c、U7-X7-2-a）；数据已存在，缺页面。模板：「可调参数观察」新增。通用要求见 [README.md](README.md)。玩法类型：参数调节观察。

## ①玩法规则与动手怎么学会
- 画面：一个燃烧示意场景，旁边有开关（可燃物有无、氧气有无、温度是否达到着火点）。学生每次调一个因素，点「试一试」看是否燃烧，记入记录表。
- 完成条件：找出燃烧的全部必要条件（逐个关掉某因素观察）。动手学会：控制变量，一次只改一个。
- `matches` 两项走既有配对界面，另加「连线后看现象」反馈，不另起模板。

## ②文件结构与类名
- 沿用 `VariableControlExperiment{id, safety, factors, varied, expectedResult, explain}`；新增纯 Dart 判定 `lib/content/variable_dial_judge.dart`：`DialState`（因素名到开关状态）、`evaluate(VariableControlExperiment, DialState) → DialOutcome{result, isControlled}`（只改了一个因素才算有效对照）。
- `lib/slices/experiment/variable_dial_page.dart`：`VariableDialPage({required VariableControlExperiment experiment, void Function(bool)? onFinished})`、`ObservationLog`。
- 测试：`test/variable_dial_judge_test.dart`、`test/variable_dial_page_test.dart`。

## ③状态管理
`StatefulWidget`；当前开关与记录表放页面 State；同时改多个因素时提示「一次只改一个」，不扣分。

## ④接口
共通同 README §B；题库：控制变量题、配对题（已有数据）。

## ⑤数据字段（新课只填）
`factors[]`、`varied`、`expectedResult`、`explain`、`safety`。

## ⑥样板
`lib/slices/experiment/prediction_page.dart`。

## ⑦专属测试
- 三个因素全满足燃烧；去掉任一则不燃烧；`evaluate` 对「同时改两个因素」判 `isControlled=false`。
- 数据：`varied` 必须在 `factors` 中；非法抛 `FormatException`。
- 页面无倒计时；记录表可回看。

## ⑧成长主线（不实现）
产出：「探究者」；读取：学完 u07.l1。事件名 `chemistry.dial.condition_found`。
