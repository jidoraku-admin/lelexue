import 'package:material_ui/material_ui.dart';

import 'lx_ui.dart';

/// 版心（S-65-a，视觉 v2 §10 取证退回项）：宽屏时内容居中、限制最大宽度并整体放大字号与间距。
/// 宽度不超过 [wideBreakpoint] 时原样返回子组件，小屏行为不变。
class LxContentFrame extends StatelessWidget {
  const LxContentFrame({
    super.key,
    required this.child,
    this.maxWidth,
  });

  /// ≥此宽度用 1200 版心（宽屏标准）。
  static const double desktopBreakpoint = 1000;
  static const double desktopMaxWidth = 1200;

  /// ≥1600 用 1580 版心，字号再 ×[LxTheme.ultraTextScale]（1000–1599 保持 1200）。
  static const double ultraBreakpoint = LxTheme.ultraBreakpoint;
  static const double ultraMaxWidth = LxTheme.ultraMaxContentWidth;


  /// 大于此宽度才启用版心。
  static const double wideBreakpoint = 800;
  static const double defaultMaxWidth = 1040;

  /// 宽屏下字号与间距的放大倍数。
  static const double wideScale = 1.25;

  final Widget child;
  /// 显式指定则优先；缺省：800–999 为 [defaultMaxWidth]，≥1000 为 [desktopMaxWidth]。
  final double? maxWidth;

  /// 当前宽度下的版心最大宽。
  static double maxWidthFor(double width) =>
      width >= ultraBreakpoint
          ? ultraMaxWidth
          : (width >= desktopBreakpoint ? desktopMaxWidth : defaultMaxWidth);

  /// 当前宽度下的放大倍数：宽屏为 [wideScale]，否则 1。
  static double scaleOf(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w <= wideBreakpoint) return 1.0;
    return w >= ultraBreakpoint ? wideScale * LxTheme.ultraTextScale : wideScale;
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (mq.size.width <= wideBreakpoint) return child;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        key: const Key('lx-content-frame'),
        constraints: BoxConstraints(maxWidth: maxWidth ?? maxWidthFor(mq.size.width)),
        child: MediaQuery(
          data: mq.copyWith(
            textScaler: TextScaler.linear(mq.textScaler.scale(1) * scaleOf(context)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// 学页内容区（S-76-h）：内容比可用高度矮时垂直居中，避免下方大片空白；
/// 内容更高时照常滚动，起点与滚动行为与普通 SingleChildScrollView 一致。
/// 父级高度无界（已处在滚动容器里）时退化为普通滚动，不强行撑高。
class LxCenteredScroll extends StatelessWidget {
  const LxCenteredScroll({
    super.key,
    required this.child,
    this.crossAxisAlignment = CrossAxisAlignment.start,
  });

  final Widget child;

  /// 水平方向对齐；默认靠左，与原学页文字一致。
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        if (!c.hasBoundedHeight) return SingleChildScrollView(child: child);
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: c.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: crossAxisAlignment,
              children: [child],
            ),
          ),
        );
      },
    );
  }
}
