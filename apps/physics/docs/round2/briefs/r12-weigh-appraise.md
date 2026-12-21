# R12 称量与鉴宝（第六章密度，模板 T6）

依据：`../assessment.md` R12（测密度 3.0）。通用约定见 [README.md](README.md)，T6 骨架见 [r1-templates.md](r1-templates.md)。样板：现有 `lib/ch06_density_observation_page.dart`（`Ch06DensityObservationPage`，数据 `ch06-observation-density.json`、逻辑 `ch06_density_observation.dart`）与 T3 `t3_gauge`（量具读数）。同时作 6-1～6-3 学习屏只读版。

## 1. 玩法与动手
一座托盘天平、一盒砝码、一个量筒、一块「宝石」。
1. **称质量**：把宝石放左盘，往右盘**拖砝码、拨游码**，天平横梁摆动，平衡时读出质量 m。
2. **量体积**：量筒里有水，把宝石放入，水面上升，读两次示数之差得体积 V。
3. **算密度**：自己填 ρ = m/V（单位 g/cm³），系统对照「物质密度表」告诉它像哪种物质，判断真假（鉴宝）。
学会：天平怎么读、排水法测体积、密度公式及其应用；错了提示该步骤的原因（「砝码加多了，横梁偏右」）。

## 2. 文件结构与类名
- `lib/templates/t6_weigh/t6_weigh.dart`（纯逻辑）：
  ```dart
  double balanceMass(List<double> weightsG, double riderG);             // 右盘砝码＋游码
  double beamTilt(double leftG, double rightG, {double maxDeg = 12});   // 正负表示偏向，平衡为 0
  bool balanced(double leftG, double rightG, {double tolG = 0.2});
  double cylinderRise(double v0Ml, double v1Ml);                        // 排水法体积（cm³）
  double density(double massG, double volCm3);                          // 体积≤0 抛 ArgumentError
  String? matchSubstance(double rho, Map<String, double> table, {double tol = 0.15}); // 查物质密度表
  ```
- `lib/templates/t6_weigh/t6_weigh_page.dart`：`class T6WeighPage extends StatefulWidget`（构造同 r1 骨架）；私有 `_BalancePainter`、`_CylinderPainter`；量筒读数复用 T3 `gaugeCorrect`（`kind: cylinder`）。
- 「鉴宝应用页」判定**先做成数据**：`substance_table.json`（物质→密度 g/cm³，原创数值取教材通用范围）；`matchSubstance` 读表即可。若数据做不成（如需多物质混合题），才写专用类 `AppraisePage`，并在初稿 PR 写明理由。
- 数据 `weigh_appraise.json`：`scenes[{id, item{name,massG,volCm3,claimed}, weightSet[], cylinder{maxMl,division,v0}, goal:mass/volume/density/appraise}]`；`ch06-boss-page.json` 已有宝石称重主题，沿用其命名。

## 3. 状态管理
`_leftG`（固定）、`_weights`（右盘砝码列表，可撤回）、`_rider`、`_v0`/`_v1`、`_step`（称重/量体积/算密度）、`_tier`、`_misses`。

## 4. 共通组件与接口
`LxButton`；拖放用自有手势（砝码拖到右盘）；题库 `ch06-mass-density.json`、`ch06-density-calculation.json`、`ch06-density-application.json` 保留进 R10 过关考验。

## 5. 单元测试
`balanceMass`、`beamTilt` 符号与平衡；`balanced` 容差边界；`cylinderRise`；`density` 体积为 0 抛错；`matchSubstance` 命中与未命中；密度表每项 > 0；场景数据 `massG/volCm3` 推出的密度落在表内某物质容差内（可鉴宝）；`testWidgets`：拖砝码→横梁摆动参数变→平衡→读质量→放宝石→读体积→填密度→鉴宝结论；砝码可撤回；readOnly 无提交。

## 6. 不累七条
①一件宝石约 1–2 分钟，5 件约 5 分钟，可停；②一屏一步（称／量／算分屏）；③无计时；④同步骤类型连续 ≤3；⑤连错降档（自动显示平衡提示线、量筒刻线放大）；⑥鉴宝完成先肯定并入收集册；⑦无社交。

## 7. 来源与许可证
玩法类型：配平类＋鉴宝/收集类（只借类型）；密度值为通用物理常识；自写绘制；不新增依赖。
