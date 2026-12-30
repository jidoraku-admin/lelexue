/// 复习页共用件：顶部「今天该复习 N 个」条、条目卡片。五科换数据即可。
library review_kit;

import 'package:material_ui/material_ui.dart';

import 'lx_ui.dart';

/// 复习页顶部的一行小横条：「今天该复习 N 个」＋可选进度「第 i / N 个」。
/// 窄屏只占一行（约 56 高），不挤题目。[count] 为 0 时显示「今天没有要复习的」。
class ReviewDueBar extends StatelessWidget {
  const ReviewDueBar({
    super.key,
    required this.count,
    this.position,
    this.subject,
  });

  /// 今天该复习的个数。
  final int count;

  /// 正在复习第几个（从 1 起）；null 不显示。
  final int? position;

  /// 学科 wireName，决定点缀色；null 用品牌色。
  final String? subject;

  @override
  Widget build(BuildContext context) {
    final color =
        subject == null ? LxColors.brandStart : LxColors.subjectColor(subject!);
    final text = count > 0 ? '今天该复习 $count 个' : '今天没有要复习的';
    return Container(
      key: const Key('review-due-bar'),
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(LxTheme.cardRadius),
      ),
      child: Row(
        children: [
          Icon(Icons.replay_rounded,
              size: 20, color: Color.alphaBlend(const Color(0x55000000), color)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: LxColors.text)),
          ),
          if (position != null && count > 0)
            Text('第 $position / $count 个',
                style: const TextStyle(
                    fontSize: 14, color: LxColors.textSecondary)),
        ],
      ),
    );
  }
}

/// 复习条目卡片：白底圆角卡，上面一行小标题（如知识点名），下面是内容。
class ReviewItemCard extends StatelessWidget {
  const ReviewItemCard({
    super.key,
    required this.child,
    this.title,
    this.subject,
  });

  final Widget child;
  final String? title;
  final String? subject;

  @override
  Widget build(BuildContext context) {
    final color =
        subject == null ? LxColors.brandStart : LxColors.subjectColor(subject!);
    return LxCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Row(children: [
              Container(
                width: 6,
                height: 18,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title!,
                    key: const Key('review-card-title'),
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: LxColors.textSecondary)),
              ),
            ]),
            const SizedBox(height: 10),
          ],
          child,
        ],
      ),
    );
  }
}
