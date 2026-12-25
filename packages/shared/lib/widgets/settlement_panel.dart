/// 统一结算页组件（S-73-a）。只接收数据，不调用接口，不计算经验或积分。
/// 星级随首次正确率变化；乐乐按成绩换表情；提供「下一步 / 再玩一组 / 回到课」按钮；
/// 可选显示新得古籍或经验提示。不显示任何内部编号或字样。
library settlement_panel;

import 'package:flutter/widgets.dart';

import 'lx_ui.dart';
import 'mascot.dart';

/// 星级：按首次正确率给 0～3 星。≥90% 三星，≥60% 两星，≥30% 一星，其余零星。
/// 答对 3/6（50%）只得一星，不再白送三星。
int settlementStars(int firstTryCorrect, int total) {
  if (total <= 0) return 0;
  final r = firstTryCorrect.clamp(0, total) / total;
  if (r >= 0.9) return 3;
  if (r >= 0.6) return 2;
  if (r >= 0.3) return 1;
  return 0;
}

/// 乐乐表情：三星开心，两星加油，其余想一想（鼓励而不责备）。
MascotPose settlementPose(int stars) => switch (stars) {
  3 => MascotPose.happy,
  2 => MascotPose.cheer,
  _ => MascotPose.think,
};

String settlementHeadline(int stars) => switch (stars) {
  3 => '太棒了！',
  2 => '做得不错！',
  1 => '再练一练就更好了',
  _ => '别灰心，再来一次',
};

/// 本局学到的一个知识点：标题 + 各科已有的讲解文字（不另写）。
class SettlementLearnedItem {
  const SettlementLearnedItem({required this.title, required this.explanation});
  final String title;
  final String explanation;
}

class SettlementPanel extends StatelessWidget {
  const SettlementPanel({
    super.key,
    required this.firstTryCorrect,
    required this.total,
    this.rewardText,
    this.learned = const [],
    this.onNext,
    this.onReplay,
    this.onBackToLesson,
    this.nextLabel = '下一步',
  });

  /// 首次作答就答对的题数。
  final int firstTryCorrect;
  final int total;

  /// 可选：新得古籍或经验提示，例如「获得古籍《论语》」「经验 +20」。
  final String? rewardText;

  /// 可选：「这一局学到了什么」，列出本局涉及的知识点，点开看讲解（S-73-d）。
  final List<SettlementLearnedItem> learned;

  /// 下一步：有后继关时传入并进入后继关；没有后继关时传 null，用 [onBackToLesson] 回课。
  /// 按钮固定在面板底部，上方内容滚动。
  final VoidCallback? onNext;
  final VoidCallback? onReplay;
  final VoidCallback? onBackToLesson;
  final String nextLabel;

  @override
  Widget build(BuildContext context) {
    final stars = settlementStars(firstTryCorrect, total);
    final shown = total <= 0 ? 0 : firstTryCorrect.clamp(0, total);
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Mascot(settlementPose(stars), size: 140),
        const SizedBox(height: 12),
        Text(
          settlementHeadline(stars),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: LxColors.text,
          ),
        ),
        const SizedBox(height: 12),
        LxStars(count: stars, size: 44),
        const SizedBox(height: 8),
        Text(
          '一次答对 $shown / $total 题',
          style: const TextStyle(fontSize: 16, color: LxColors.textSecondary),
        ),
        if (rewardText != null && rewardText!.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: LxColors.explainBg,
              borderRadius: BorderRadius.circular(LxTheme.cardRadius),
            ),
            child: Text(
              rewardText!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: LxColors.text,
              ),
            ),
          ),
        ],
        if (learned.isNotEmpty) ...[
          const SizedBox(height: 16),
          SettlementLearnedList(items: learned),
        ],
      ],
    );
    final buttons = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (onNext != null)
          LxButton.primary(label: nextLabel, onPressed: onNext),
        if (onReplay != null) ...[
          const SizedBox(height: 12),
          LxButton.secondary(label: '再玩一组', onPressed: onReplay),
        ],
        if (onBackToLesson != null) ...[
          const SizedBox(height: 12),
          LxButton.secondary(label: '回到课', onPressed: onBackToLesson),
        ],
      ],
    );
    final hasButtons =
        onNext != null || onReplay != null || onBackToLesson != null;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: LayoutBuilder(
          builder: (context, c) {
            // 高度有限：按钮固定在底部，上方内容滚动（S-76-b）。
            if (c.hasBoundedHeight) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                      child: body,
                    ),
                  ),
                  if (hasButtons)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                      child: buttons,
                    ),
                ],
              );
            }
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  body,
                  if (hasButtons) ...[const SizedBox(height: 24), buttons],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// 「这一局学到了什么」：每个知识点一行，点开显示讲解，再点收起。
class SettlementLearnedList extends StatefulWidget {
  const SettlementLearnedList({super.key, required this.items});
  final List<SettlementLearnedItem> items;

  @override
  State<SettlementLearnedList> createState() => _SettlementLearnedListState();
}

class _SettlementLearnedListState extends State<SettlementLearnedList> {
  final Set<int> _open = {};

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '这一局学到了什么',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: LxColors.text,
          ),
        ),
        for (var i = 0; i < widget.items.length; i++) ...[
          const SizedBox(height: 8),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(
              () => _open.contains(i) ? _open.remove(i) : _open.add(i),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: LxColors.explainBg,
                borderRadius: BorderRadius.circular(LxTheme.cardRadius),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.items[i].title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: LxColors.text,
                          ),
                        ),
                      ),
                      Text(
                        _open.contains(i) ? '收起' : '点开看',
                        style: const TextStyle(
                          fontSize: 14,
                          color: LxColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  if (_open.contains(i)) ...[
                    const SizedBox(height: 6),
                    Text(
                      widget.items[i].explanation,
                      style: const TextStyle(
                        fontSize: 15,
                        color: LxColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
