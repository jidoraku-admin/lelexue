import 'package:material_ui/material_ui.dart';

/// 版心（S-65-a，视觉 v2 §10 取证退回项）：宽屏时内容居中、限制最大宽度并整体放大字号与间距。
/// 宽度不超过 [wideBreakpoint] 时原样返回子组件，小屏行为不变。
class LxContentFrame extends StatelessWidget {
  const LxContentFrame({
    super.key,
    required this.child,
    this.maxWidth = defaultMaxWidth,
  });

  /// 大于此宽度才启用版心。
  static const double wideBreakpoint = 800;
  static const double defaultMaxWidth = 1040;

  /// 宽屏下字号与间距的放大倍数。
  static const double wideScale = 1.25;

  final Widget child;
  final double maxWidth;

  /// 当前宽度下的放大倍数：宽屏为 [wideScale]，否则 1。
  static double scaleOf(BuildContext context) =>
      MediaQuery.sizeOf(context).width > wideBreakpoint ? wideScale : 1.0;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (mq.size.width <= wideBreakpoint) return child;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        key: const Key('lx-content-frame'),
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: MediaQuery(
          data: mq.copyWith(
            textScaler: TextScaler.linear(mq.textScaler.scale(1) * wideScale),
          ),
          child: child,
        ),
      ),
    );
  }
}
