// MA-302：玩法页答案反馈的统一外观——对了 ✓（绿）、错了 ✗（红）+ 红色边，不只靠颜色。
// 只包一层，不改原有反馈文字和 Key，原来按文字查找的测试照常能找到。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';

class MathVerdict extends StatelessWidget {
  const MathVerdict({super.key, required this.ok, required this.child});

  /// true=对了，false=错了。
  final bool ok;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final color = ok ? const Color(0xFF2E7D32) : const Color(0xFFC62828);
    return Container(
      key: Key(ok ? 'verdict-ok' : 'verdict-wrong'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        border: Border.all(color: color, width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            label: ok ? '对' : '错',
            excludeSemantics: true,
            child: Text(
              ok ? '✓' : '✗',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w900,
                fontSize: 18,
                height: 1.2,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// MA-303：答错后的统一帮助——「视视提示：正确做法」一句 + 「回去看讲解」按钮（回到讲这种玩法的屏）。
/// 所有操作玩法答错都用它：✗ 由 [MathVerdict] 给出，本组件补提示和回讲解，两者都自动滚入可见。
class MathWrongHelp extends StatelessWidget {
  const MathWrongHelp({
    super.key,
    this.hint,
    this.hintKey,
    this.onBackToLearn,
    this.backKey,
  });

  /// 正确做法或一句讲清（来自题目的 hint 或页面文案）；为空不显示。
  final String? hint;
  final Key? hintKey;
  final VoidCallback? onBackToLearn;
  final Key? backKey;

  @override
  Widget build(BuildContext context) {
    if (hint == null && onBackToLearn == null) return const SizedBox.shrink();
    return MathEnsureVisible(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hint != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('视视提示：$hint', key: hintKey),
            ),
          if (onBackToLearn != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: LxButton.secondary(
                key: backKey,
                label: '回去看讲解',
                onPressed: onBackToLearn,
              ),
            ),
        ],
      ),
    );
  }
}
