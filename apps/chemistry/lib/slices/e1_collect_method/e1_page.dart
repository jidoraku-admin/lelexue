import '../../content/chemistry_assets.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/e1_question_loader.dart';
import '../../content/question.dart';
import '../../scoring/chemistry_scoring.dart';
import '../quiz_page.dart';
import '../report_entry.dart';

/// E1：氧气的收集方法（学科内选择题，k001）。题目从数据文件加载（C2-01）。
class E1Page extends StatefulWidget {
  const E1Page({super.key, required this.scoring, this.questions});

  final ChemistryScoring scoring;

  /// 测试可直接注入题目；为空时从资源包加载。
  final List<Question>? questions;

  @override
  State<E1Page> createState() => _E1PageState();
}

class _E1PageState extends State<E1Page> {
  late final Future<List<Question>> _questions = widget.questions != null
      ? Future.value(widget.questions)
      : loadE1Questions(chemistryBundle);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Question>>(
      future: _questions,
      initialData: widget.questions,
      builder: (context, snap) {
        final qs = snap.data;
        if (qs == null) {
          return LessonScaffold(
            subject: 'chemistry',
            title: 'E1 氧气的收集',
            report: ChemReportButton(targetId: 'E1 氧气的收集'),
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
          title: 'E1 氧气的收集',
          questions: qs,
          scoring: widget.scoring,
        );
      },
    );
  }
}
