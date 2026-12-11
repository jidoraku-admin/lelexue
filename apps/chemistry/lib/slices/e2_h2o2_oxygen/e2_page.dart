import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../../content/chemistry_content.dart';
import '../../content/question.dart';
import '../../content/unit1_question_loader.dart';
import '../../scoring/chemistry_scoring.dart';
import '../quiz_page.dart';

/// E2 题组在第二单元题目数据中的标识（C2-02，0024：题目来自数据文件）。
const String unit2SetE2 = 'U2-E2';

/// 从第二单元题目数据读取 E2 题组。
Future<List<Question>> loadE2Questions() async {
  final raw = await rootBundle.loadString(
    unitQuestionsAssetPath(2),
    cache: false,
  );
  final data = parseUnitQuestions(raw);
  return data.of(unit2SetE2);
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
  late final Future<List<Question>> _questions = loadE2Questions();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Question>>(
      future: _questions,
      builder: (context, snap) {
        final questions = snap.data;
        if (questions == null) {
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
          questions: questions,
          scoring: widget.scoring,
          safetyNotice: e2SafetyNotice,
        );
      },
    );
  }
}
