// 「本册学完啦」卡片（五科共用）：整册的课都学完、练到位后，放在科目首页/单元目录上方。
// 只收数据和回调：没考过 → 主按钮去期末考试；已考过 → 显示成绩，主按钮「换题重考」。
import 'package:material_ui/material_ui.dart';

import 'lx_ui.dart';

/// 用法：
/// ```dart
/// VolumeDoneCard(
///   subject: 'math',
///   message: '本册学完啦！休息一下，看看远处吧。',
///   examLabel: '去期末考试',
///   onExam: () => openFinalExam(),
///   score: lastFinalScore,          // null＝还没考过
///   scoreLabel: '期末考试 $lastFinalScore 分',
///   retakeLabel: '换题重考',
///   onRetake: () => openFinalExam(),
/// )
/// ```
class VolumeDoneCard extends StatelessWidget {
  const VolumeDoneCard({
    super.key,
    required this.subject,
    this.title = '本册学完啦',
    required this.message,
    required this.examLabel,
    required this.onExam,
    this.score,
    this.scoreLabel,
    this.retakeLabel = '换题重考',
    this.onRetake,
  });

  /// 科目代码（math/english/chinese/physics/chemistry），决定强调色。
  final String subject;
  final String title;

  /// 一句鼓励的话（不写「落后」「未完成」）。
  final String message;

  /// 没考过时的主按钮文字与回调。
  final String examLabel;
  final VoidCallback onExam;

  /// 已考过的成绩；非 null 时显示 [scoreLabel] 并把主按钮换成 [retakeLabel]（回调 [onRetake]，缺省同 [onExam]）。
  final int? score;
  final String? scoreLabel;
  final String retakeLabel;
  final VoidCallback? onRetake;

  @override
  Widget build(BuildContext context) {
    final color = LxColors.subjectColor(subject);
    final taken = score != null;
    return LxCard(
      key: const Key('volume-done-card'),
      large: true,
      padding: const EdgeInsets.all(20),
      child: LayoutBuilder(
        builder: (context, box) {
          final narrow = box.maxWidth < 560;
          final text = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(Icons.emoji_events_rounded, color: color, size: 28),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      title,
                      key: const Key('volume-done-title'),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                message,
                key: const Key('volume-done-message'),
                style: const TextStyle(fontSize: 16, height: 1.5),
              ),
              if (taken) ...[
                const SizedBox(height: 6),
                Text(
                  scoreLabel ?? '成绩 $score 分',
                  key: const Key('volume-done-score'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ],
          );
          final button = LxButton.primary(
            key: Key(taken ? 'volume-done-retake' : 'volume-done-exam'),
            label: taken ? retakeLabel : examLabel,
            onPressed: taken ? (onRetake ?? onExam) : onExam,
            expand: narrow,
          );
          if (narrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [text, const SizedBox(height: 12), button],
            );
          }
          return Row(
            children: [
              Expanded(child: text),
              const SizedBox(width: 16),
              button,
            ],
          );
        },
      ),
    );
  }
}
