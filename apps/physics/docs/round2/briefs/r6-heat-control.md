# R6 火候控制（第三章熔化凝固、沸腾，模板 T4）

依据：`../assessment.md` R6（熔化 3.0、沸腾 3.0）。通用约定见 [README.md](README.md)。样板：现有 `lib/ch03_boiling_observation_page.dart`、`lib/ch03_melting_observation_page.dart`（数据 `ch03-boiling-observation.json`、`ch03-melting-observation.json`；`typedef BoilingPoint = ({int minute, double temp})` 在 `ch03_boiling_observation.dart:50`）。同时作 3-2、3-3 学习屏只读版。

## 1. 玩法与动手
一个烧杯与酒精灯。学生用「大火／小火／关火」三档**实时控制加热**，温度曲线随时间实时绘出（每秒一个点，一局约 1–2 分钟画面时间，可暂停）。场景：
- 熔化：冰（晶体）与蜡（非晶体）两条曲线并排；学生要在曲线「走平」时点「它在吸热吗？」两选一，再看到「继续吸热但温度不变」的说明。
- 沸腾：水加热到沸点后曲线走平，关火即停；目标「让水一直沸腾」需持续加热，说明沸腾要继续吸热。
学会：晶体有固定熔点、熔化时温度不变；沸腾时温度不变且需继续吸热。

## 2. 文件结构与类名
- `lib/templates/t4_curve/t4_curve.dart`（纯逻辑）：
  ```dart
  class Substance { const Substance({required this.name, required this.meltPoint, required this.boilPoint, required this.crystalline, required this.specificHeat, required this.mass}); final String name; final double meltPoint, boilPoint, specificHeat, mass; final bool crystalline; }
  typedef CurvePoint = ({double t, double temp, String phase}); // phase: solid/melting/liquid/boiling/gas
  List<CurvePoint> simulateHeating(Substance s, List<double> powerSeq, double dt); // 教学简化模型：平台期吸热不升温
  bool plateauFound(List<CurvePoint> c, {double tolC = 0.5, int minLen = 5});
  ```
  教学简化模型只用于演示，不做热力学精确计算；系数写进数据 `latentSteps`，**不写死**。
- `lib/templates/t4_curve/t4_curve_page.dart`：`class T4CurvePage extends StatefulWidget`（构造同 r1 骨架）；私有 `_CurvePainter`（坐标轴、网格、平台高亮）。
- 数据 `heat_control.json`：`scenes[{id, substance, powerLevels[], goal{plateauAt, askReason, keepBoiling}}]`。

## 3. 状态管理
`_powerSeq`（List<double>，每秒追加当前档位）、`_running`、`_paused`、`_asked`；`Ticker`/`Timer.periodic` 在 `dispose` 取消，暂停不丢点。

## 4. 共通组件与接口
`LxButton`；题库：保留原观测的 3 次预测对照与 2 道选择，移入 R10「过关考验」。

## 5. 单元测试
`simulateHeating`：晶体在熔点出现 `melting` 段且温度不变，非晶体无平台；沸点处同理；功率为 0 不升温；`plateauFound` 边界；数据缺键；`testWidgets`：点大火→曲线点数增长→进入平台→弹出「它在吸热吗」→答对出说明；暂停/继续；readOnly 自动播放且无提问；`dispose` 后无 pending timer。

## 6. 不累七条
①一局约 1–2 分钟，可暂停；②一屏一杯；③无倒计时（时间轴是实验时间，**不限时**）；④同物质类型连续 ≤3；⑤连错降档（自动给提示线）；⑥通过先肯定；⑦无社交。

## 7. 来源与许可证
玩法类型：模拟经营里「控制火候」（只借类型）；曲线用自写 `CustomPainter`；不新增依赖。
