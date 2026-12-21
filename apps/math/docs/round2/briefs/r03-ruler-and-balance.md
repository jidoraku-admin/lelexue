# R3 刻度尺与天平

【开发｜数学｜#4438】范围：第 3 单元 3–6 课（长度换算、千米、质量单位、估测），并补 1–2 课题量。模板 T3 刻度尺、T4 天平（新增）。通用要求见 [README.md](README.md)。**工作量大，建议拆成 R3a 刻度尺、R3b 天平两个实现行。**

## ①玩法规则与动手怎么学会
- 刻度尺：拖物体到尺上，拖端点量出长度；换单位时刻度与读数同步变化（1 厘米＝10 毫米看得见）。
- 天平：拖物体到一端，拖砝码到另一端，直到平衡；换单位（克、千克）时砝码块数当场变化（1 千克＝1000 克）。
- 判定：量出的数等于目标（允许误差档，由数据 `tolerance` 给）；称量是砝码总质量等于物体质量。
- 玩法类型：平衡称重类、量尺沙盒。

## ②文件结构与类名
- `lib/build/measure_judge.dart`：`MeasureItem{id, knowledgePointId, prompt, kind(length|mass), valueBase, allowedUnits, weightSteps, tolerance, hint}`；`judgeMeasure`；`parseMeasureItems`。
- `lib/build/measure_page.dart`：`MeasurePracticePage` 内含 `RulerBoard`、`BalanceBoard` 两个 widget（模板 T3、T4）。现有 `lib/tools/tool_pages.dart` 的 `RulerTool` 并入时保持原对外签名。
- 数据：`assets/pep/g3a/data/math-g3-unit03-measure-items.json`（长度已有 `math-g3-unit03-build-items.json` 的 B4 题，不动）。测试：`test/measure_judge_test.dart`、`test/measure_test.dart`。

## ③状态管理
页面 State 存摆放；单位换算只用 `lengthUnitMm` 这类常量表（放判定文件），页面不写死倍数。

## ④接口
共通同 README §B。题库：`variant: "measure_length"`、`"measure_mass"`（新增「称量」），`length` 的 B4 扩到 3–6 课题。

## ⑤数据字段（新课只填）
物体名与图、长度或质量（毫米或克为单位）、允许的单位、砝码档位、误差档。

## ⑥样板
`lib/build/length_page.dart` + `length_judge.dart`（B4 条块搭长度，同一单位体系）。

## ⑦专属测试
- 1 千克物体：1000 克砝码与 1 千克砝码都判对；偏差给「重了／轻了」方向，不给数值。
- 千米题：长度用米为基准存，不溢出 int 的换算测试。
- 不可达（砝码档位凑不出）数据解析抛 `FormatException`。
- 估测关：允许误差内判对，超出判错。

## ⑧成长主线（不实现）
产出：刻度尺、砝码（背包可带进其他科称量玩法）；读取：学会换算后解锁估测关。事件名 `math.measure.done`。
