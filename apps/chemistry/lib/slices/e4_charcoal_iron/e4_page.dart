import 'package:material_ui/material_ui.dart';

import '../../content/chemistry_assets.dart';
import '../../content/chemistry_edition.dart';
import '../../content/unit1_question_loader.dart';
import '../../scoring/chemistry_scoring.dart';
import '../quiz_page.dart';

/// E4 题组在第二单元题目数据中的标识（H-10：题目与安全提示来自数据文件）。
const String unit2SetE4 = 'U2-E4';

/// E4 题目数据文件路径（与 E1、E3 一样独立成文件，不计入单元 1★ 门控）。
String get e4QuestionsAssetPath =>
    chemistryAssetPath('data/chemistry_unit2_e4_questions.json');

/// 从第二单元题目数据读取 E4 题组与安全提示。
Future<UnitQuestionSet> loadE4Data() async => parseUnitQuestions(
  await chemistryBundle.loadString(e4QuestionsAssetPath, cache: false),
);

/// E4：木炭、铁丝在氧气中燃烧（学科内现象预测，k004）。
///
/// 玩法留在学科内，不使用共通框架。每一步都显示安全提示（设计稿第 3 节）。
class E4Page extends StatefulWidget {
  const E4Page({super.key, required this.scoring});

  final ChemistryScoring scoring;

  @override
  State<E4Page> createState() => _E4PageState();
}

class _E4PageState extends State<E4Page> {
  late final Future<UnitQuestionSet> _data = loadE4Data();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UnitQuestionSet>(
      future: _data,
      builder: (context, snap) {
        final data = snap.data;
        if (data == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('E4 木炭、铁丝在氧气中燃烧')),
            body: Center(
              child: snap.hasError
                  ? const Text('题目加载失败，请稍后重试')
                  : const CircularProgressIndicator(),
            ),
          );
        }
        return QuizPage(
          title: 'E4 木炭、铁丝在氧气中燃烧',
          questions: data.of(unit2SetE4),
          scoring: widget.scoring,
          safetyNotice: data.notices[unit2SetE4],
        );
      },
    );
  }
}
