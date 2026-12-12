import 'package:material_ui/material_ui.dart';

import '../domain/minor_mode.dart';
import 'minor_mode_scope.dart';

/// 未成年人模式入口闸门（WBS 17.7，英语-112，#907）：
/// 功能 [feature] 被当前策略关闭时，不渲染 [child]（显示 [fallback]，默认为空）。
/// 英语 MVP 暂无社交与消费入口；日后新增此类入口必须包在本闸门里。
class MinorGate extends StatelessWidget {
  const MinorGate({
    super.key,
    required this.feature,
    required this.child,
    this.fallback = const SizedBox.shrink(),
  });

  final GatedFeature feature;
  final Widget child;
  final Widget fallback;

  @override
  Widget build(BuildContext context) =>
      MinorModeScope.of(context).isAllowed(feature) ? child : fallback;
}
