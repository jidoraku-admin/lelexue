import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// 化学各玩法过关后的统一结算页（共通 [SettlementPanel]）。
/// 乐乐按成绩给表情、星级随首次正确率、「下一步／回到课」、「这一局学到了什么」点开看讲解。
/// 讲解文字只用本玩法已有的讲解，不另写。
class ChemSettlement extends StatelessWidget {
  const ChemSettlement({
    super.key,
    required this.firstTryCorrect,
    required this.total,
    required this.learned,
    this.onReplay,
  });

  final int firstTryCorrect;
  final int total;
  final List<SettlementLearnedItem> learned;
  final VoidCallback? onReplay;

  @override
  Widget build(BuildContext context) {
    void back() => Navigator.of(context).maybePop();
    return SettlementPanel(
      key: const Key('chem-settlement'),
      firstTryCorrect: firstTryCorrect,
      completed: true, // 进入结算即做完一组；中途退出不会到这里（S-76-g）
      total: total,
      learned: learned,
      onNext: back,
      onReplay: onReplay,
      onBackToLesson: back,
    );
  }
}
