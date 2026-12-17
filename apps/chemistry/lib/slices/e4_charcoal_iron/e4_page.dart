import 'package:material_ui/material_ui.dart';

import '../../content/chemistry_assets.dart';
import '../../content/e4_question_loader.dart';
import '../../scoring/chemistry_scoring.dart';
import '../quiz_page.dart';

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
  late final Future<E4Content> _content = loadE4Content(chemistryBundle);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<E4Content>(
      future: _content,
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
          questions: data.questions,
          scoring: widget.scoring,
          safetyNotice: data.safetyNotice,
        );
      },
    );
  }
}
