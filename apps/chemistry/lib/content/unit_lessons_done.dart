/// 单元页「已完成 N / M 课」（C-IN-103，C-IN-324 改口径，五科统一）。
///
/// 完成一课＝学完且练到 1★：已学完（没有学内容的课不看这一步）、练习至少 1★。
/// 「闯」是加分项，只亮灯、得奖，不影响完成。只升不降，不倒计时、不提落后、不排名。
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// 一节课的三步情况；完成只看学与练，闯不计。[hasLearn]/[hasChallenge] 为 false 表示该课没有这一步。
class LessonDoneFlags {
  const LessonDoneFlags({
    required this.hasLearn,
    required this.learned,
    required this.practiced,
    required this.hasChallenge,
    required this.challenged,
  });

  final bool hasLearn;
  final bool learned;
  final bool practiced;
  final bool hasChallenge;
  final bool challenged;

  bool get done => (!hasLearn || learned) && practiced;
}

/// 已完成的课数。
int lessonsDoneCount(Iterable<LessonDoneFlags> lessons) =>
    lessons.where((l) => l.done).length;

/// 文案：「已完成 N / M 课」。
String unitLessonsDoneText(int done, int total) => '已完成 $done / $total 课';

class UnitLessonsDone extends StatelessWidget {
  const UnitLessonsDone({super.key, required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    if (total <= 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        unitLessonsDoneText(done, total),
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: LxColors.text,
        ),
      ),
    );
  }
}
