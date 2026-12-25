import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../domain/error_explanation.dart';

/// 错因讲解卡（WBS 7.4）：独立组件，同步渲染预写文字，无网络与异步等待，满足「1 秒内显示」。
class ErrorExplanationCard extends StatelessWidget {
  const ErrorExplanationCard({
    super.key,
    required this.explanation,
    this.onBackToLearn,
  });

  final ErrorExplanation explanation;

  /// 给出时显示「回到学习」，跳回学习关对应屏（设计 §3 答错回链）。
  final VoidCallback? onBackToLearn;

  Widget _section(String title, String body, Key key) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontFamily: LxTheme.fontFamily,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(body, key: key),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return LxCard(
      padding: EdgeInsets.zero,
      key: const Key('error-explanation-card'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _section('规则', explanation.rule, const Key('ee-rule')),
            _section('正确用法', explanation.correctUsage, const Key('ee-usage')),
            _section('本题错在哪里', explanation.whyWrong, const Key('ee-why')),
            if (onBackToLearn != null)
              Align(
                alignment: Alignment.centerRight,
                child: LxButton.secondary(
                  key: const Key('ee-back-to-learn'),
                  onPressed: onBackToLearn,
                  label: '回到学习',
                  expand: false,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
