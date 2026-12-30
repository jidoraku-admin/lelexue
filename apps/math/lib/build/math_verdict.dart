// MA-302：玩法页答案反馈的统一外观——对了 ✓（绿）、错了 ✗（红）+ 红色边，不只靠颜色。
// 只包一层，不改原有反馈文字和 Key，原来按文字查找的测试照常能找到。
import 'package:material_ui/material_ui.dart';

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
