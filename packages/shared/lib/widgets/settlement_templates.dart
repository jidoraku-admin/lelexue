/// 五科共用的结算页版面模板（数学新版抽出）。只管排版和按钮规则，不含判分与进度。
library settlement_templates;

import 'package:material_ui/material_ui.dart';

import 'lx_ui.dart';
import 'settlement_panel.dart';
import 'unit_templates.dart';

/// 一个结算按钮：文字、Key、回调。
typedef SettlementAction = ({String label, Key key, VoidCallback onTap});

/// 固定在结算页底栏的按钮条。规则（总监定，五科一致）：
/// 没到 1★，主按钮（实心）是 [replay]（「再练一组」），[forward] 为白底；
/// 到了 1★，主按钮是 [forward]（「下一步…」），[replay]（「再玩一组」）为白底。
/// 两个按钮并排居中，窄屏自动换行，宽 300、最大总宽 640。
///
/// - 只有一个按钮：另一个传 null，剩下的那个就是主按钮。
/// - [backToLesson]：第三个「回到课」，文字按钮样式，放在两个按钮下面一行（可空）。
class LessonBottomBar extends StatelessWidget {
  const LessonBottomBar({
    super.key,
    required this.reached,
    this.replay,
    this.forward,
    this.backToLesson,
  }) : assert(replay != null || forward != null || backToLesson != null);

  /// 是否已到 1★。
  final bool reached;
  final SettlementAction? replay;
  final SettlementAction? forward;
  final SettlementAction? backToLesson;

  @override
  Widget build(BuildContext context) {
    final first = reached ? forward : replay;
    final second = reached ? replay : forward;
    final SettlementAction? primary = first ?? second;
    final SettlementAction? other = first == null ? null : second;
    return Padding(
      key: const Key('settlement-bottom-bar'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (primary != null)
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    if (other != null)
                      SizedBox(
                        width: 300,
                        child: LxButton.secondary(
                          key: other.key,
                          label: other.label,
                          onPressed: other.onTap,
                        ),
                      ),
                    SizedBox(
                      width: 300,
                      child: LxButton.primary(
                        key: primary.key,
                        label: primary.label,
                        onPressed: primary.onTap,
                      ),
                    ),
                  ],
                ),
              if (backToLesson != null)
                TextButton(
                  key: backToLesson!.key,
                  onPressed: backToLesson!.onTap,
                  child: Text(backToLesson!.label),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 结算主区：宽屏左边乐乐、星级和对错数，右边一张卡列错题与对应知识点；窄屏单列。
/// [learned] 为空时不分栏。按钮由外面的 [LessonBottomBar] 固定在下面。
///
/// 用法：`Expanded(child: SettlementLayout(firstTryCorrect: 4, total: 6, rewardText: '还要再练：本课名',
/// learned: [SettlementLearnedItem(...)], learnedTitle: '这一局的错题'))`。
class SettlementLayout extends StatelessWidget {
  const SettlementLayout({
    super.key,
    required this.firstTryCorrect,
    required this.total,
    this.rewardText,
    this.learned = const [],
    this.learnedTitle = '这一局的错题',
    this.onReplay,
    this.onBackToLesson,
    this.learnedCardKey = const Key('settlement-learned-card'),
    this.completed = true,
    this.note,
    this.replayLabel = '再玩一组',
    this.backLabel = '回到课',
    this.backAsLink = false,
    this.starsOverride,
  });

  /// 再玩一次按钮的文案（传给 [SettlementPanel.replayLabel]）。
  final String replayLabel;

  /// 回到课按钮文案。
  final String backLabel;

  /// 「回到课」是否做成小字链接。
  final bool backAsLink;

  /// 这一轮是否打完（传给 [SettlementPanel.completed]）；默认 true。
  final bool completed;

  /// 一小段文字插槽（如「还要再练：本课名」「补题只记一次」），显示在结算主区上方；null 不显示。
  final Widget? note;

  /// 学科自己定星数时传入（传给 [SettlementPanel.starsOverride]）；null 沿用全站口径。
  final int? starsOverride;

  final int firstTryCorrect;
  final int total;
  final String? rewardText;
  final List<SettlementLearnedItem> learned;
  final String learnedTitle;
  final VoidCallback? onReplay;
  final VoidCallback? onBackToLesson;
  final Key learnedCardKey;

  @override
  Widget build(BuildContext context) {
    final body = _body(context);
    if (note == null) return body;
    return Column(
      children: [
        Padding(
          key: const Key('settlement-note'),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: note!,
        ),
        Expanded(child: body),
      ],
    );
  }

  Widget _body(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= kTemplateWideBreakpoint;
    if (!wide || learned.isEmpty) {
      return SettlementPanel(
        firstTryCorrect: firstTryCorrect,
        total: total,
        starsOverride: starsOverride,
        rewardText: rewardText,
        learned: learned,
        learnedTitle: learnedTitle,
        onReplay: onReplay,
        onBackToLesson: onBackToLesson,
        completed: completed,
        pinActions: true,
        replayLabel: replayLabel,
        backLabel: backLabel,
        backAsLink: backAsLink,
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 5,
          child: SettlementPanel(
            firstTryCorrect: firstTryCorrect,
            total: total,
            starsOverride: starsOverride,
            rewardText: rewardText,
            onReplay: onReplay,
            onBackToLesson: onBackToLesson,
            completed: completed,
            pinActions: true,
            replayLabel: replayLabel,
            backLabel: backLabel,
            backAsLink: backAsLink,
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          flex: 6,
          // 错题只有一两条时卡片高度随内容、上下居中，不留大片空白；条多了整块可滚动。
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(0, 16, 16, 8),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (box.maxHeight - 24).clamp(0.0, double.infinity),
                ),
                child: Align(
                  alignment: Alignment.center,
                  child: SizedBox(
                    width: double.infinity,
                    child: LxCard(
                      key: learnedCardKey,
                      padding: const EdgeInsets.all(20),
                      child: SettlementLearnedList(
                        items: learned,
                        title: learnedTitle,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
