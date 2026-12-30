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
class LessonBottomBar extends StatelessWidget {
  const LessonBottomBar({
    super.key,
    required this.reached,
    required this.replay,
    required this.forward,
  });

  /// 是否已到 1★。
  final bool reached;
  final SettlementAction replay;
  final SettlementAction forward;

  @override
  Widget build(BuildContext context) {
    final primary = reached ? forward : replay;
    final other = reached ? replay : forward;
    return Padding(
      key: const Key('settlement-bottom-bar'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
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
  });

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
    final wide = MediaQuery.sizeOf(context).width >= kTemplateWideBreakpoint;
    if (!wide || learned.isEmpty) {
      return SettlementPanel(
        firstTryCorrect: firstTryCorrect,
        total: total,
        rewardText: rewardText,
        learned: learned,
        learnedTitle: learnedTitle,
        onReplay: onReplay,
        onBackToLesson: onBackToLesson,
        completed: true,
        pinActions: true,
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
            rewardText: rewardText,
            onReplay: onReplay,
            onBackToLesson: onBackToLesson,
            completed: true,
            pinActions: true,
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          flex: 6,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 16, 16, 8),
            child: LxCard(
              key: learnedCardKey,
              padding: EdgeInsets.zero,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: SettlementLearnedList(
                  items: learned,
                  title: learnedTitle,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
