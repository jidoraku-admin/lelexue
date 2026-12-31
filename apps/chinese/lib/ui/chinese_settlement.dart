// 语文结算页接入共用模板（settlement_templates）：主区 SettlementLayout + 固定底栏 LessonBottomBar。
// 规则（总监定，五科一致）：没到 1★，主按钮是「再练一组」；到了 1★，主按钮是「下一步」，「再玩一组」为白底。
// 本文件只拼接，不判分、不算星级（星级口径用共通 settlementStars）。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart'
    show
        LessonBottomBar,
        LxButton,
        LxCard,
        SettlementLearnedList,
        SettlementPanel,
        kTemplateWideBreakpoint,
        SettlementLayout,
        SettlementLearnedItem,
        settlementStars;

/// 结算页出现时通知的回调（课内玩法用它记「这一课单局最佳星」，口径与结算页同一套 settlementStars）。
/// 入口在打开课内玩法前设置，页面退出后恢复；不在课内时为空。
class ChineseSettlementHook {
  static void Function(int firstTryCorrect, int total)? onSettled;
}

/// 结算页挂上去：出现时（initState，一次）通知 [ChineseSettlementHook.onSettled]。
class SettlementReport extends StatefulWidget {
  const SettlementReport({
    super.key,
    required this.firstTryCorrect,
    required this.total,
    required this.child,
  });
  final int firstTryCorrect;
  final int total;
  final Widget child;

  @override
  State<SettlementReport> createState() => _SettlementReportState();
}

class _SettlementReportState extends State<SettlementReport> {
  @override
  void initState() {
    super.initState();
    final cb = ChineseSettlementHook.onSettled;
    if (cb != null) {
      // 不在构建期间改状态：下一帧再通知。
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => cb(widget.firstTryCorrect, widget.total),
      );
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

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
  return SettlementReport(
    firstTryCorrect: firstTryCorrect,
    total: total,
    child: Column(
      key: key,
      children: [
        Expanded(
          child: Builder(
            builder: (context) => _body(
              context,
              firstTryCorrect: firstTryCorrect,
              total: total,
              rewardText: rewardText,
              learned: learned,
              learnedTitle: learnedTitle,
            ),
          ),
        ),
        if (onReplay == null)
          _SingleBar(forward: forward)
        else
          LessonBottomBar(reached: reached, replay: replay, forward: forward),
      ],
    ),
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

/// 宽屏：左边乐乐与星级、右边错题卡，两块都垂直居中，错题卡高度随内容（共用 SettlementLayout
/// 的右卡撑满整列，错题只有一两条时留大片空白，所以语文这里自己排）。窄屏仍用共用模板。
Widget _body(
  BuildContext context, {
  required int firstTryCorrect,
  required int total,
  String? rewardText,
  required List<SettlementLearnedItem> learned,
  required String learnedTitle,
}) {
  final wide = MediaQuery.sizeOf(context).width >= kTemplateWideBreakpoint;
  if (!wide || learned.isEmpty) {
    return SettlementLayout(
      firstTryCorrect: firstTryCorrect,
      total: total,
      rewardText: rewardText,
      learned: learned,
      learnedTitle: learnedTitle,
    );
  }
  return Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1200),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 5,
            child: SettlementPanel(
              firstTryCorrect: firstTryCorrect,
              total: total,
              rewardText: rewardText,
              completed: true,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            flex: 6,
            child: Center(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(0, 16, 16, 8),
                children: [
                  LxCard(
                    key: const Key('settlement-learned-card'),
                    padding: const EdgeInsets.all(20),
                    child: SettlementLearnedList(
                      items: learned,
                      title: learnedTitle,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
