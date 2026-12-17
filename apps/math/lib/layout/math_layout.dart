// 数学统一布局（MA-44-b，五科口径）：宽屏内容区最大宽 840 居中；
// 目录/课/关卡入口用左对齐卡片；作答按钮高≥48、字号≥18，手机单列、宽屏两列。
import 'package:material_ui/material_ui.dart';

const double mathMaxContentWidth = 840;
const double mathTwoColumnBreakpoint = 600;

/// 把子内容限制在最大宽 840 并水平居中。
class MathContentWidth extends StatelessWidget {
  const MathContentWidth({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: mathMaxContentWidth),
      child: child,
    ),
  );
}

/// 左对齐入口卡片：标题≥16、副标题≥13、行高≥56，右侧显示星级或进度。
class MathEntryCard extends StatelessWidget {
  const MathEntryCard({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.leading,
    this.trailingKey,
    this.bottom,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final String? trailing;
  final IconData? leading;
  final Key? trailingKey;

  /// 标题与副标题下方的附加内容（如课站点的三盏灯）。
  final Widget? bottom;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                if (leading != null) ...[
                  Icon(leading),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (subtitle != null)
                        Text(subtitle!, style: const TextStyle(fontSize: 13)),
                      ?bottom,
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    trailing!,
                    key: trailingKey,
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 作答按钮的统一样式：高≥48、字号≥18。
final ButtonStyle mathAnswerButtonStyle = ElevatedButton.styleFrom(
  minimumSize: const Size(0, 48),
  textStyle: const TextStyle(fontSize: 18),
  alignment: Alignment.centerLeft,
);

/// 选项区：窄屏单列，宽屏（≥600）两列。
class MathOptionGrid extends StatelessWidget {
  const MathOptionGrid({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final two = c.maxWidth >= mathTwoColumnBreakpoint;
        final w = two ? (c.maxWidth - 12) / 2 : c.maxWidth;
        return Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [for (final ch in children) SizedBox(width: w, child: ch)],
        );
      },
    );
  }
}
