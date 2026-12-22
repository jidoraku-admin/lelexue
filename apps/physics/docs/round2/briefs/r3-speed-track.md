# R3 赛道测速场（P2 平均速度、P3 匀速变速，模板 T1）

依据：`../assessment.md` R3（P2 2.0、P3 2.3）。通用约定见 [README.md](README.md)，T1 骨架见 [r1-templates.md](r1-templates.md)。样板：`lib/ch01_lab_puzzle.dart`。

## 1. 玩法与动手
- **测速场（P2）**：赛道上一辆小车匀速或加速通过。学生拖「秒表」到起点、拖「终点旗」到某位置，量出路程 s 与时间 t（画面直接读出），再在算式条里填 v = s/t 并选单位；答案核对沿用 `judgeSpeedAnswer`。
- **匀速侦探（P3）**：屏上是小车的 s–t 图，学生拖 4–5 个时间点，看对应路程；若相邻等时间间隔内路程相等就是匀速，点「匀速」或「变速」提交。画面里小车同步运动。
- 学会什么：s、t 从画面量出而不是题干给；匀速＝单位时间走相同路程。错了只提示原因，不扣分。

## 2. 文件结构与类名
- `lib/templates/t1_param/t1_logic.dart`（共用，见 r1）。
- `lib/templates/t1_param/speed_track_page.dart`：`class SpeedTrackPage extends StatefulWidget`，构造 `({super.key, this.sceneId, this.mode = TemplateMode.practice, this.onDone, this.source})`；私有 `_TrackPainter`。
- `lib/templates/t1_param/uniform_detective_page.dart`：`class UniformDetectivePage`，同构造；纯逻辑 `bool isUniform(List<({double t, double s})> pts, {double tol = 0.05})` 放 `lib/core/uniform_motion.dart` 旁新文件 `t1_uniform.dart`（先读现有 `core/uniform_motion.dart` 并复用，不重复实现）。
- 数据：`speed_track.json`（`scenes[]`：路段表 `legs[{s,t}]`、小车运动 `motion:uniform/accel`、容差）、`uniform_detective.json`。

## 3. 状态管理
本地 `StatefulWidget`：`_stopwatchPos`、`_flagPos`、`_answer`、`_tier`、`_misses`。纯逻辑无状态。成绩经 `onDone` 一次上报；掌握步骤沿用旧 `p2_speed_page`、`p3_uniform_page` 在 `entry.dart` 的写入方式。

## 4. 共通组件与题库接口
`LxButton`；`SpeedJudgement judgeSpeedAnswer(String input, double trueMetersPerSecond)`（`lib/core/speed_answer.dart:68`）；题库 `ch01-p2-speed.json`、`ch01-p3-uniform.json` 的路程/时间数值直接转成场景数据。

## 5. 样板
`Ch01LabPuzzlePage`（调参→读 s、t→判 v 区间）。

## 6. 单元测试
数据键齐全/缺键；`isUniform` 的匀速、变速、容差边界；`judgeSpeedAnswer` 与旧页同组样例结果相同；`testWidgets`：拖秒表与终点旗→读出 s、t→填答案→正确/错误文案、可再试；readOnly 下无提交；连错 2 次降档；同一场景类型连续 ≤3。

## 7. 不累七条
①5 场景约 5 分钟可停；②一屏一赛道；③无倒计时（秒表是读数工具，**不倒数、不限时**）；④同类场景连续 ≤3；⑤连错降档；⑥通过先肯定；⑦无社交。

## 8. 来源与许可证
玩法类型：竞速/测量类（只借类型）；原创画面与数值；不新增依赖。
