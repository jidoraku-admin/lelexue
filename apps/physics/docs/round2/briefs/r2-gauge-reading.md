# R2 量具读数台（试点 2，模板 T3）

依据：`../assessment.md` R2（P1 趣味 2.3）；样板：`lib/ch01_lab_puzzle.dart`。通用约定与 T3 公共骨架见 [README.md](README.md)、[r1-templates.md](r1-templates.md)。覆盖知识点 1-1 刻度尺、3-1 温度计、6-1 天平；第一版只做**刻度尺**，温度计、天平只加数据与画法，不另写页。

## 1. 玩法规则与动手怎么学会
- 画面：一把刻度尺和一个待测物体（铅笔、橡皮等）。学生**拖动物体**使左端对准某条刻线；点「放大」得到刻线放大图，看到物体右端落在两条刻线之间的位置。
- 读数方式：先在放大图上读到分度值（mm），再用「十分之几格」滑块**估读下一位**；系统显示组合读数，学生点「就是这个」提交。
- 动手学会什么：分度值是最小一格；估读只估一位；起点不对准零刻线时要做减法（模式 `offset` 场景）。画面本身给出答案依据，错了不扣分，提示说原因（「右端在 3.4 与 3.5 之间，再看估读位」）。
- 一组 5 个场景，难度由数据 `tier` 控制：基础（零刻线对齐）→ 标准（起点不在零）→ 提高（分度值 0.5 cm 的粗尺）。连续错 2 次降一档。

## 2. 文件结构与类名
- `lib/templates/t3_gauge/t3_gauge.dart`（纯逻辑）：
  ```dart
  class GaugeSpec { const GaugeSpec({required this.kind, required this.min, required this.max, required this.division, required this.unit}); final String kind; final double min, max, division; final String unit; }
  double gaugeReading(GaugeSpec g, double objPos);                 // 物体位置→真实读数，按分度值量化到估读位
  bool gaugeCorrect(GaugeSpec g, double answer, double truth);     // 容差 = 估读位一格 = g.division / 10，复用 rulerToleranceCm 口径：isCorrectRulerLength
  double reduceByOffset(double endReading, double startReading);   // offset 场景：末读数 − 起读数
  GaugeSpec parseGaugeSpec(Map<String, dynamic> j);
  ```
- `lib/templates/t3_gauge/t3_gauge_data.dart`：`class T3Scene {id, tier, GaugeSpec gauge, double objStart, double objLength, String? hintKey}`；`class T3Data implements TemplateData`；`T3Data parseT3Data(String source)`；`const t3TextKeys`。
- `lib/templates/t3_gauge/t3_gauge_page.dart`：`class T3GaugePage extends StatefulWidget`（构造见 r1 公共骨架）；私有 `_GaugePainter extends CustomPainter`，量具类型靠 `gauge.kind` 分派（`ruler` 先实现；`thermometer`、`balance` 在 R2 后续迭代加画法，不在本页范围）。
- 数据：`assets/pep/g8a/data/t3_gauge_ruler.json`（`texts` + `scenes[]` 至少 10 个，基础 4、标准 4、提高 2，题量来自 `ch01-p1-ruler.json` 的类型并原创数值）。
- 注册：在 `lib/entry.dart` 第一章第 1 课练习入口把原 P1 页替换为 `T3GaugePage(sceneId: …, onDone: …)`；原 P1 页与 `ch01-p1-ruler.json` **保留**到验收通过再删，回退只需改入口。

## 3. 状态管理
`StatefulWidget` 本地状态：`_objPos`（拖动位置）、`_zoom`（bool）、`_estimate`（0–9）、`_tier`、`_misses`、`_solved`。纯逻辑函数无状态。进度只在 `_solved` 时经 `onDone(TemplateResult)` 上报一次；不改 `ChapterProgress` 结构。掌握步骤沿用旧 P1 页在 `lib/entry.dart` 里的写入方式（初稿前先读该入口的 onPassed 回调并照做）；`lib/growth_export.dart` 的 `PhysicsGrowthExport` 只读导出，本页不改、不新增事件。

## 4. 调用的共通组件与题库接口
- `LxButton.primary(label:, onPressed:, expand:)`（放大/提交），`LxEmptyState`（数据加载失败）。
- 现有判定：`bool isCorrectRulerLength(double answerCm, double trueCm)`（`lib/core/readings.dart:16`），本页对 `kind: ruler` 直接调用，保证与旧 P1 判定一致；`rulerDivisionCm = 0.1`、`rulerToleranceCm = 0.02`。
- 题库：`ch01-p1-ruler.json` 的读数类题只作**数值与类型参考**，T3 的场景由 `t3_gauge_ruler.json` 自带，不新增题库接口；掌握事件仍沿用 P1 原知识点 id（取自旧 P1 页的入口接线），保证星级口径不变。

## 5. 样板
`Ch01LabPuzzlePage`：`source` 注入、`parse…Data` + `…TextKeys` 键校验、`tierAfterMisses` 降档、纯逻辑独立文件。

## 6. 必须带的单元测试（`test/templates/t3_gauge_test.dart`）
1. `parseT3Data`：键齐全；缺键、`division <= 0`、`min >= max` 抛 `FormatException`。
2. `gaugeReading`：分度值 0.1 cm 时 3.47 → 量化到估读位 3.47；物体位置越界夹到量程内。
3. `gaugeCorrect`：答 3.45 对真值 3.47 为真（容差 0.02）；3.40 为假；与 `isCorrectRulerLength` 对同一组 20 个样例结果相同。
4. `reduceByOffset(8.30, 2.00) == 6.30`。
5. 降档：提高档连错 2 次变标准；基础档不变（对照 `tierAfterMisses`）。
6. `testWidgets`：打开（注入 `source`）→ 拖动物体 → 点放大 → 调估读滑块 → 提交正确 → 出现 `solved` 文案并触发一次 `onDone`；提交错误 → 出现原因提示、可再试、`onDone` 零调用。
7. readOnly 模式：提交按钮不存在，`onDone` 零调用。
8. 同一 `tier` 连续场景不超过 3 个（校验数据 `order`）。

## 7. 不累七条
①5 个场景约 5 分钟，可随时退出，位置不保存但已过场景记录；②一屏一把尺一个物体；③无计时、无扣分；④同一量具同一档连续 ≤3 个；⑤连错 2 次降档并提示「换个简单点的」；⑥完成先说「你读准了 N 个」，不提数量不足；⑦不加社交。

## 8. 来源与许可证
玩法类型：拖动对准类（只借类型）；分度值与估读规则为教材通用知识，题目数值原创；不新增依赖。

## 9. 验收
刻度尺 10 个场景可玩；判定与旧 P1 一致；放大图能看清估读位；第一章第 1 课学习屏的 `t3_gauge` 只读版可用（R0 的 placeholder 减 1）。
