import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';

/// 英语玩法统一结算页（EN-T-400）：套共通的 [SettlementPanel]。
/// 乐乐按成绩给表情，星级随首次正确率，按钮为「再来一组 / 回到课」，
/// 「这一局学到了什么」点开看课本里已有的释义，不另写内容。
class EnglishSettlement extends StatelessWidget {
  const EnglishSettlement({
    super.key,
    required this.firstTryCorrect,
    required this.total,
    required this.learned,
    required this.onReplay,
    required this.onBack,
    this.replayLabel = '再来一组',
  });

  final int firstTryCorrect;
  final int total;
  final List<SettlementLearnedItem> learned;
  final VoidCallback onReplay;
  final VoidCallback onBack;
  final String replayLabel;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SettlementPanel(
      firstTryCorrect: firstTryCorrect,
      total: total,
      learned: learned,
      nextLabel: replayLabel,
      onNext: onReplay,
      onBackToLesson: onBack,
    ),
  );
}
