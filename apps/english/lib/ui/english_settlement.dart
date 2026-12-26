import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';

/// 英语玩法统一结算页（EN-T-400）：套共通的 [SettlementPanel]。
/// 乐乐按成绩给表情，星级随首次正确率，按钮为「再来一组 / 回到课」，
/// 「这一局学到了什么」点开看课本里已有的释义，不另写内容。
/// 一局玩法的成绩：首次答对数、总数、这一局学到的条目。
class GameOutcome {
  const GameOutcome({
    required this.firstTryCorrect,
    required this.total,
    required this.learned,
  });
  final int firstTryCorrect;
  final int total;
  final List<SettlementLearnedItem> learned;
}

class EnglishSettlement extends StatelessWidget {
  const EnglishSettlement({
    super.key,
    required this.firstTryCorrect,
    required this.total,
    required this.learned,
    required this.onReplay,
    required this.onBack,
    this.replayLabel = '再来一组',
    this.completed = true,
    this.onResult,
    this.onEmbeddedFinish,
  });

  /// 练一练（EN-T-494）里嵌套玩时给出：不显示本局结算页，改把成绩交给外层，由外层统一结算。
  final void Function(GameOutcome outcome)? onEmbeddedFinish;

  /// 结算页出现时只调用一次（课内练把玩法当「练」步骤时，用来回写步骤星级）。
  final void Function(int firstTryCorrect, int total)? onResult;

  final int firstTryCorrect;
  final int total;
  final List<SettlementLearnedItem> learned;
  final VoidCallback onReplay;
  final VoidCallback onBack;
  final String replayLabel;

  /// 做完一组才会进入本结算页，默认 true（EN-T-530）：0 星也写「调整之后做成了」。
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final embedded = onEmbeddedFinish;
    if (embedded != null) {
      return _ResultOnce(
        onResult: () => embedded(
          GameOutcome(
            firstTryCorrect: firstTryCorrect,
            total: total,
            learned: learned,
          ),
        ),
        child: const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }
    return _build();
  }

  Widget _build() => _ResultOnce(
    onResult: onResult == null ? null : () => onResult!(firstTryCorrect, total),
    child: Scaffold(
      body: SettlementPanel(
        firstTryCorrect: firstTryCorrect,
        total: total,
        completed: completed,
        learned: learned,
        nextLabel: replayLabel,
        onNext: onReplay,
        onBackToLesson: onBack,
      ),
    ),
  );
}

class _ResultOnce extends StatefulWidget {
  const _ResultOnce({required this.child, this.onResult});
  final Widget child;
  final VoidCallback? onResult;

  @override
  State<_ResultOnce> createState() => _ResultOnceState();
}

class _ResultOnceState extends State<_ResultOnce> {
  @override
  void initState() {
    super.initState();
    final cb = widget.onResult;
    if (cb != null) WidgetsBinding.instance.addPostFrameCallback((_) => cb());
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
