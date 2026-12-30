// 语文结算页接入共用模板（settlement_templates）：主区 SettlementLayout + 固定底栏 LessonBottomBar。
// 规则（总监定，五科一致）：没到 1★，主按钮是「再练一组」；到了 1★，主按钮是「下一步」，「再玩一组」为白底。
// 本文件只拼接，不判分、不算星级（星级口径用共通 settlementStars）。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart'
    show
        LessonBottomBar,
        LxButton,
        SettlementLayout,
        SettlementLearnedItem,
        settlementStars;

/// 语文答题页答完后的结算：内容区自己滚动，按钮固定在底栏。
///
/// [onReplay] 为空时（如分组中途）不放「再练」，只留 [onForward]。
Widget chineseSettlement({
  Key? key,
  required int firstTryCorrect,
  required int total,
  required VoidCallback onForward,
  VoidCallback? onReplay,
  String forwardLabel = '下一步',
  String? rewardText,
  List<SettlementLearnedItem> learned = const [],
  String learnedTitle = '这一局的错题',
}) {
  final reached = settlementStars(firstTryCorrect, total) >= 1;
  final forward = (
    label: forwardLabel,
    key: const ValueKey('settlement-forward'),
    onTap: onForward,
  );
  final replay = (
    label: reached ? '再玩一组' : '再练一组',
    key: const ValueKey('settlement-replay'),
    onTap: onReplay ?? onForward,
  );
  return Column(
    key: key,
    children: [
      Expanded(
        child: SettlementLayout(
          firstTryCorrect: firstTryCorrect,
          total: total,
          rewardText: rewardText,
          learned: learned,
          learnedTitle: learnedTitle,
        ),
      ),
      if (onReplay == null)
        _SingleBar(forward: forward)
      else
        LessonBottomBar(reached: reached, replay: replay, forward: forward),
    ],
  );
}

class _SingleBar extends StatelessWidget {
  const _SingleBar({required this.forward});
  final ({String label, Key key, VoidCallback onTap}) forward;

  @override
  Widget build(BuildContext context) => Padding(
    key: const Key('settlement-bottom-bar'),
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
    child: Center(
      child: SizedBox(
        width: 300,
        child: LxButton.primary(
          key: forward.key,
          label: forward.label,
          onPressed: forward.onTap,
        ),
      ),
    ),
  );
}
