import '../../content/chemistry_assets.dart';
import '../../content/chemistry_edition.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/question.dart';
import '../../content/unit1_question_loader.dart';
import '../../scoring/chemistry_scoring.dart';
import '../quiz_page.dart';
import '../report_entry.dart';

/// E4 题组在第二单元题目数据中的标识（H-10，0024：题目来自数据文件）。
const String unit2SetE4 = 'U2-E4';

typedef E4Data = ({List<Question> questions, String notice});

/// 从第二单元题目数据读取 E4 题组与安全提示。
Future<E4Data> loadE4Questions() async {
  final raw = await chemistryBundle.loadString(
    chemistryAssetPath('data/chemistry_unit2_e4_questions.json'),
    cache: false,
  );
  final data = parseUnitQuestions(raw);
  return (questions: data.of(unit2SetE4), notice: data.notice('E4'));
}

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
  late final Future<E4Data> _data = loadE4Questions();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<E4Data>(
      future: _data,
      builder: (context, snap) {
        final data = snap.data;
        if (data == null) {
          return LessonScaffold(
            subject: 'chemistry',
            title: 'E4 木炭、铁丝在氧气中燃烧',
            report: ChemReportButton(targetId: 'E4 木炭、铁丝在氧气中燃烧'),
            onClose: () => Navigator.of(context).maybePop(),
            body: Center(
              child: snap.hasError
                  ? const Text(
                      '题目加载失败，请稍后重试',
                      style: TextStyle(color: LxColors.text),
                    )
                  : const LxSkeleton(height: 120, delay: Duration.zero),
            ),
          );
        }
        return QuizPage(
          experiment: true,
          title: 'E4 木炭、铁丝在氧气中燃烧',
          questions: data.questions,
          scoring: widget.scoring,
          safetyNotice: data.notice,
        );
      },
    );
  }
}
