import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// 单元地图课站点的「学、练、闯」三盏灯（C-IN-15）。
/// 亮灯用图标加文字区分，不只靠颜色；[challengeOpen] 为 false 表示该课没有「闯」，不画这盏灯（决定 0081 第 17 条：概念课不留空入口）。
/// 「练」灯还差的一个知识点：[label] 是题干摘要，[onTap] 直接去练。
class MissingPoint {
  const MissingPoint({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;
}

class LessonLights extends StatelessWidget {
  const LessonLights({
    super.key,
    required this.lessonId,
    required this.learned,
    required this.practiced,
    required this.challenged,
    required this.challengeOpen,
    this.onLearn,
    this.onPractice,
    this.onChallenge,
    this.learnHint = '本课没有学习内容',
    this.practiceHint = '先学完再练',
    this.challengeHint = '先练再闯',
    this.practiceNeed,
    this.practiceMissing = const [],
    this.challengeNeed,
    this.showNeed = true,
  });

  final String lessonId;
  final bool learned;
  final bool practiced;
  final bool challenged;
  final bool challengeOpen;

  /// 点灯进入对应环节（C-IN-170）；为 null 表示现在还不能进，点击时显示对应的一行提示。
  final VoidCallback? onLearn;
  final VoidCallback? onPractice;
  final VoidCallback? onChallenge;
  final String learnHint;
  final String practiceHint;
  final String challengeHint;

  /// 灯没亮时写在灯下面的一行条件（为 null 不写）；让孩子知道还差什么，不白做。
  final String? practiceNeed;
  final List<MissingPoint> practiceMissing;
  final String? challengeNeed;

  /// false 时只画三盏灯（单元页课卡里用）；课页上才写「还差什么」。
  final bool showNeed;

  Widget _light(
    BuildContext context,
    String key,
    String label,
    bool on,
    VoidCallback? go,
    String hint,
  ) {
    return Padding(
      padding: const EdgeInsets.only(right: 2),
      child: InkWell(
        key: Key('chem-lesson-$lessonId-light-$key-tap'),
        onTap: () {
          if (go != null) {
            go();
            return;
          }
          final m = ScaffoldMessenger.maybeOf(context);
          m?.hideCurrentSnackBar();
          m?.showSnackBar(
            SnackBar(
              key: Key('chem-lesson-$lessonId-light-$key-hint'),
              content: Text(hint),
              duration: const Duration(seconds: 2),
            ),
          );
        },
        // 点击热区至少 44 高（灯与字本身仍小）。
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            key: Key('chem-lesson-$lessonId-light-$key'),
            children: [
              Icon(
                on ? Icons.lightbulb_rounded : Icons.lightbulb_outline_rounded,
                size: 16,
                color: on ? LxColors.sun : LxColors.textSecondary,
              ),
              const SizedBox(width: 2),
              Text(
                label,
                semanticsLabel: on ? '$label 已亮' : '$label 未亮',
                style: const TextStyle(
                  fontSize: 12,
                  color: LxColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 一行放下：放不下时缩灯图标和间距，字号保持 12。
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _light(context, 'learn', '学', learned, onLearn, learnHint),
              _light(
                context,
                'practice',
                '练',
                practiced,
                onPractice,
                practiceHint,
              ),
              if (challengeOpen)
                _light(
                  context,
                  'challenge',
                  '闯',
                  challenged,
                  onChallenge,
                  challengeHint,
                ),
            ],
          ),
        ),
        if (showNeed && !practiced && practiceNeed != null) ...[
          Text(
            practiceNeed!,
            key: Key('chem-lesson-$lessonId-practice-need'),
            style: const TextStyle(fontSize: 12, color: LxColors.textSecondary),
          ),
          if (practiceMissing.isNotEmpty)
            Wrap(
              spacing: 6,
              children: [
                for (var i = 0; i < practiceMissing.length && i < 3; i++)
                  ActionChip(
                    key: Key('chem-lesson-$lessonId-missing-$i'),
                    label: Text(
                      practiceMissing[i].label,
                      style: const TextStyle(fontSize: 12),
                    ),
                    onPressed: practiceMissing[i].onTap,
                  ),
              ],
            ),
          if (practiceMissing.length > 3)
            Text(
              '还有 ${practiceMissing.length - 3} 个，先练上面这几个',
              key: Key('chem-lesson-$lessonId-missing-more'),
              style: const TextStyle(
                fontSize: 12,
                color: LxColors.textSecondary,
              ),
            ),
        ] else if (showNeed &&
            !challenged &&
            challengeOpen &&
            challengeNeed != null)
          Text(
            challengeNeed!,
            key: Key('chem-lesson-$lessonId-challenge-need'),
            style: const TextStyle(fontSize: 12, color: LxColors.textSecondary),
          ),
      ],
    ),
  );
}
