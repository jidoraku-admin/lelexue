import 'package:material_ui/material_ui.dart';

/// 电脑宽屏上把页面内容限制在版心宽度（与「练」「补救」页的 900 一致），
/// 输入框、选项条、按钮不再拉满整屏；手机宽度不受影响。
class EnContentWidth extends StatelessWidget {
  const EnContentWidth({super.key, required this.child, this.maxWidth = 900});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}
