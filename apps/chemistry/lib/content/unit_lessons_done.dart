/// 单元页「这个单元学了 N / M 课」（C-IN-103）。
///
/// 课学完＝学、练、闯都过：已学完（没有学内容的课不看这一步）、练习至少 1★、
/// 有闯关配方的课还要闯关通过。只数已学，不倒计时、不提落后、不排名。
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// 一节课的三步完成情况。[hasLearn]/[hasChallenge] 为 false 表示该课没有这一步。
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

  bool get done =>
      (!hasLearn || learned) && practiced && (!hasChallenge || challenged);
}

/// 已学完的课数。
int lessonsDoneCount(Iterable<LessonDoneFlags> lessons) =>
    lessons.where((l) => l.done).length;

/// 文案：「这个单元学了 N / M 课」。
String unitLessonsDoneText(int done, int total) => '这个单元学了 $done / $total 课';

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
