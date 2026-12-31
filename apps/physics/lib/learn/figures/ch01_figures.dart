// 第 1 章学页「代码画的配图」登记表：键是 figure 里 code: 后面的名字，值是构造函数。
// 只由负责第 1 章配图的人改本文件（避免多人改同一个文件）；约定见 docs/planning/physics-code-figure-conventions.md。
import 'package:material_ui/material_ui.dart';

import 'ch01_frame.dart';
import 'ch01_incline.dart';
import 'ch01_measure.dart';
import 'ch01_speed.dart';

final Map<String, Widget Function()> ch01CodeFigures = {
  // 1.1（第 1 屏的 ch01_ruler_read 在 learn_code_figure.dart）
  'ch01_ruler_scale': () => const RulerScaleFig(),
  'ch01_unit_ladder': () => const UnitLadderFig(),
  'ch01_clock': () => const ClockFig(),
  'ch01_repeat': () => const RepeatMeasureFig(),
  'ch01_sight': () => const SightLineFig(),
  // 1.2
  'ch01_frame_faster': () => const FrameSceneFig(scene: FrameScene.trainFaster),
  'ch01_frame_same': () => const FrameSceneFig(scene: FrameScene.trainSame),
  'ch01_frame_car': () => const FrameSceneFig(scene: FrameScene.car),
  'ch01_frame_quiz': () => const FrameSceneFig(scene: FrameScene.quiz),
  // 1.3
  'ch01_race': () => const RaceFig(),
  'ch01_race_choose': () => const RaceFig(choose: true),
  'ch01_uniform_run': () => const UniformRunFig(),
  'ch01_motion_kind': () => const MotionKindFig(),
  'ch01_average_speed': () => const AverageSpeedFig(),
  'ch01_check_run': () => const CheckRunFig(),
  // 1.4
  'ch01_incline_watch': () => const InclineFig(mode: InclineMode.watch),
  'ch01_incline_measure': () => const InclineFig(mode: InclineMode.measure),
  'ch01_incline_quiz': () => const InclineFig(mode: InclineMode.quiz),
};
