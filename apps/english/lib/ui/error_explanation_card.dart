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
    return _EnsureVisible(
      child: LxCard(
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
      ),
    );
  }
}

/// 卡片出现时把它滚进可视范围：手机上答错后讲解在屏幕下方，不用自己下滑才看到。
class _EnsureVisible extends StatefulWidget {
  const _EnsureVisible({required this.child});

  final Widget child;

  @override
  State<_EnsureVisible> createState() => _EnsureVisibleState();
}

class _EnsureVisibleState extends State<_EnsureVisible> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.sizeOf(context).width >= 600) return; // 只处理手机竖屏
      final box = context.findRenderObject();
      if (box is! RenderBox || !box.attached) return;
      final top = box.localToGlobal(Offset.zero).dy;
      final screenH = MediaQuery.sizeOf(context).height;
      // 卡片只露一条边（离屏底不到 120）才滚；已经看得见就不动，免得把下面的按钮顶出屏。
      if (top < screenH - 120) return;
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 250),
        alignment: 0.3,
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
