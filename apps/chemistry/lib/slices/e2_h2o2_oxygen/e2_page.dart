import '../../content/chemistry_assets.dart';

import 'package:material_ui/material_ui.dart';

import '../../content/question.dart';
import '../../content/unit1_question_loader.dart';
import '../../scoring/chemistry_scoring.dart';
import '../quiz_page.dart';

/// 从第二单元题目数据读取 E2 题组与安全提示（0024：题目来自数据文件）。
Future<({List<Question> questions, String safetyNotice})>
loadE2Questions() async {
  final raw = await chemistryBundle.loadString(
    unitQuestionsAssetPath(2),
    cache: false,
  );
  final data = parseUnitQuestions(raw);
  return (
    questions: data.of(unit2SetE2),
    safetyNotice: data.safetyNoticeOf(unit2SetE2),
  );
}

/// E2：过氧化氢制氧（二氧化锰作催化剂，k002）。
///
/// 第一版为学科内交互：选择条件并预测现象，再看真实结果（#197 总监决定）。
/// 共通框架第二批（拖拽搭建）上线后，改为拖拽组装发生装置。
class E2Page extends StatefulWidget {
  const E2Page({super.key, required this.scoring});

  final ChemistryScoring scoring;

  @override
  State<E2Page> createState() => _E2PageState();
}

class _E2PageState extends State<E2Page> {
  late final Future<({List<Question> questions, String safetyNotice})>
  _questions = loadE2Questions();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<({List<Question> questions, String safetyNotice})>(
      future: _questions,
      builder: (context, snap) {
        final data = snap.data;
        if (data == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('E2 过氧化氢制氧')),
            body: Center(
              child: snap.hasError
                  ? const Text('题目加载失败，请稍后重试')
                  : const CircularProgressIndicator(),
            ),
          );
        }
        return QuizPage(
          title: 'E2 过氧化氢制氧',
          questions: data.questions,
          scoring: widget.scoring,
          safetyNotice: data.safetyNotice,
        );
      },
    );
  }
}
