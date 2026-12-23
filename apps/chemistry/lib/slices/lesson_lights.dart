import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// 单元地图课站点的「学、练、闯」三盏灯（C-IN-15）。
/// 亮灯用图标加文字区分，不只靠颜色；[challengeOpen] 为 false 表示该课暂无「闯」。
class LessonLights extends StatelessWidget {
  const LessonLights({
    super.key,
    required this.lessonId,
    required this.learned,
    required this.practiced,
    required this.challenged,
    required this.challengeOpen,
  });

  final String lessonId;
  final bool learned;
  final bool practiced;
  final bool challenged;
  final bool challengeOpen;

  Widget _light(String key, String label, bool on, {bool na = false}) {
    final text = na ? '$label 暂无' : (on ? '$label 已亮' : '$label 未亮');
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        key: Key('chem-lesson-$lessonId-light-$key'),
        children: [
          Icon(
            on ? Icons.lightbulb_rounded : Icons.lightbulb_outline_rounded,
            size: 18,
            color: on ? LxColors.sun : LxColors.textSecondary,
          ),
          const SizedBox(width: 2),
          Text(
            text,
            style: const TextStyle(fontSize: 13, color: LxColors.textSecondary),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Wrap(
      children: [
        _light('learn', '学', learned),
        _light('practice', '练', practiced),
        _light('challenge', '闯', challenged, na: !challengeOpen),
      ],
    ),
  );
}
