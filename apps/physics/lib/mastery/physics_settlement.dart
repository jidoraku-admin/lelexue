// PH-IN-83：物理各玩法过关页统一接入共通结算页（SettlementPanel）。
// 乐乐按成绩换表情，星级随首次正确率；「这一局学到了什么」只用本科已有的讲解文字，不另写。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// 过关页。[results] 为每题首次作答是否答对；[onBack] 有则显示「回到课」。
/// [rewardText] 为本科已有的星级/经验提示（空串不显示）。
Widget physicsSettlement({
  Key? key,
  required List<bool> results,
  String rewardText = '',
  List<SettlementLearnedItem> learned = const [],
  VoidCallback? onBack,
}) {
  return SettlementPanel(
    key: key,
    firstTryCorrect: results.where((r) => r).length,
    total: results.length,
    rewardText: rewardText.isEmpty ? null : rewardText,
    learned: learned,
    onBackToLesson: onBack,
  );
}
