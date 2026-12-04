import 'package:material_ui/material_ui.dart';

import '../domain/error_explanation.dart';

/// 错因讲解卡（WBS 7.4）：独立组件，同步渲染预写文字，无网络与异步等待，满足「1 秒内显示」。
class ErrorExplanationCard extends StatelessWidget {
  const ErrorExplanationCard({super.key, required this.explanation});

  final ErrorExplanation explanation;

  Widget _section(String title, String body, Key key) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(body, key: key),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Card(
      key: const Key('error-explanation-card'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _section('规则', explanation.rule, const Key('ee-rule')),
            _section('正确用法', explanation.correctUsage, const Key('ee-usage')),
            _section('本题错在哪里', explanation.whyWrong, const Key('ee-why')),
          ],
        ),
      ),
    );
  }
}
