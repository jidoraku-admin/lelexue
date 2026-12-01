import 'package:material_ui/material_ui.dart';

import '../../content/chemistry_content.dart';
import '../../scoring/chemistry_scoring.dart';
import '../quiz_page.dart';

/// E4：木炭、铁丝在氧气中燃烧（学科内现象预测，k004）。
///
/// 玩法留在学科内，不使用共通框架。每一步都显示安全提示（设计稿第 3 节）。
class E4Page extends StatelessWidget {
  const E4Page({super.key, required this.scoring});

  final ChemistryScoring scoring;

  @override
  Widget build(BuildContext context) {
    return QuizPage(
      title: 'E4 木炭、铁丝在氧气中燃烧',
      questions: e4Questions,
      scoring: scoring,
      safetyNotice: e4SafetyNotice,
    );
  }
}
