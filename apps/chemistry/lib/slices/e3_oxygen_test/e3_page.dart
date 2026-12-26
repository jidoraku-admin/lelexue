import '../../content/chemistry_assets.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/e3_question_loader.dart';
import '../../content/question.dart';
import '../../scoring/chemistry_scoring.dart';
import '../quiz_page.dart';
import '../report_entry.dart';

/// E3：氧气的检验（学科内现象预测，k003）。玩法留在学科内，不使用共通框架。
/// 题目从数据文件加载（C2-03）。
class E3Page extends StatefulWidget {
  const E3Page({super.key, required this.scoring, this.questions});

  final ChemistryScoring scoring;

  /// 测试可直接注入题目；为空时从资源包加载。
  final List<Question>? questions;

  @override
  State<E3Page> createState() => _E3PageState();
}

class _E3PageState extends State<E3Page> {
  late final Future<List<Question>> _questions = widget.questions != null
      ? Future.value(widget.questions)
      : loadE3Questions(chemistryBundle);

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
            title: 'E3 氧气的检验',
            report: ChemReportButton(targetId: 'E3 氧气的检验'),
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
          title: 'E3 氧气的检验',
          questions: qs,
          scoring: widget.scoring,
        );
      },
    );
  }
}
