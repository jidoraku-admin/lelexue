// 课卡「学、练、闯」三盏灯的点击说明：灯本身用共用 LessonLampRow，
// 这里只给每盏「没亮」的灯一句话——为什么没亮、还差什么（尤其「闯」不再点了没反应）。
import 'package:shared/progress/lesson_lamps.dart';

/// 三条说明（学、练、闯）；灯已亮的返回 null（不提示）。
List<String?> physicsLampHints(
  LessonLampState state, {
  bool unlockAll = false,
}) => [
  state.learn ? null : '点「开始学习」把这一课学完，「学」灯就亮。',
  state.practice
      ? null
      : (lampLockHint(
              state,
              tapping: LessonLampSlot.practice,
              unlockAll: unlockAll,
            ) ??
            '做完「练习与闯关」里的练习，「练」灯就亮。'),
  state.dare
      ? null
      : (lampLockHint(
              state,
              tapping: LessonLampSlot.dare,
              unlockAll: unlockAll,
            ) ??
            '通过「练习与闯关」里的闯关，「闯」灯就亮。'),
];
