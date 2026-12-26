// 物理各玩法统一结算页（PH-IN-83）：包一层共通 SettlementPanel（S-73-a）。
// 乐乐按成绩给表情，星级随首次正确率，「下一步」「再玩一组」「回到课」按钮，
// 「这一局学到了什么」点开看讲解，讲解用本科已有文字，不另写。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

class PhysicsSettlement extends StatelessWidget {
  const PhysicsSettlement({
    super.key,
    required this.results,
    this.learned = const [],
    this.summaryLine,
    this.onNext,
    this.nextLabel = '下一步',
    this.onReplay,
    this.onBackToLesson,
    this.completed = true,
  });

  /// 每题首次作答是否答对。
  final List<bool> results;
  final List<SettlementLearnedItem> learned;

  /// 可选：一句小结或通过情况，显示在星级下方。
  final String? summaryLine;
  final VoidCallback? onNext;
  final String nextLabel;
  final VoidCallback? onReplay;
  final VoidCallback? onBackToLesson;

  /// 做完一组进入结算为 true（默认，本科所有调用点都是做完才进结算）；
  /// 中途退出、先到这里的才传 false，标题保留「别灰心，再来一次」（S-76-g）。
  final bool completed;

  @override
  Widget build(BuildContext context) {
    return SettlementPanel(
      firstTryCorrect: results.where((r) => r).length,
      total: results.length,
      rewardText: summaryLine,
      learned: learned,
      onNext: onNext,
      nextLabel: nextLabel,
      onReplay: onReplay,
      onBackToLesson: onBackToLesson,
      completed: completed,
    );
  }
}
