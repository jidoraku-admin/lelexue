import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// 答错累计（C-IN-284）：玩法页里连续答错 2 次（中间答对就清零）时，给「回到学习」入口。
/// 与选择题页（QuizPage）的「连续两题没答对」同口径，不扣分。
class WrongRun {
  int _n = 0;

  /// 记一次作答：答对清零，答错加一。
  void record(bool ok) => _n = ok ? 0 : _n + 1;

  /// 连续答错是否已到 2 次。
  bool get needsLearn => _n >= 2;
}

/// 连续答错 2 次后显示：一句提示加「回到学习」按钮；[onTap] 为空（页面不是从课内进的）或
/// 还没到 2 次时不占位置。
class BackToLearnPrompt extends StatelessWidget {
  const BackToLearnPrompt({super.key, required this.run, required this.onTap});

  final WrongRun run;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (onTap == null || !run.needsLearn) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '连续两次没答对，先回到学习看一遍再来，不扣分。',
            key: Key('game-step-down-hint'),
            style: TextStyle(fontWeight: FontWeight.bold, color: LxColors.text),
          ),
          const SizedBox(height: 8),
          LxButton.secondary(
            key: const Key('game-back-to-learn'),
            expand: false,
            onPressed: onTap,
            label: '回到学习',
          ),
        ],
      ),
    );
  }
}
