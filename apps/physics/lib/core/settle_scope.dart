// 结算上报入口（PH-IN-153）：各玩法打完进统一结算页时，由 PhysicsSettlement 通知外层，
// 外层负责记课内步骤、发 mastery/events、触发 progress/sync。没有外层（单测、独立运行）时什么也不做。
import 'package:material_ui/material_ui.dart';

typedef SettledCallback = void Function(List<bool> results);

class PhysicsSettleScope extends InheritedWidget {
  const PhysicsSettleScope({
    super.key,
    required this.onSettled,
    required super.child,
  });

  /// 做完一组、进入结算页时调用，参数为每题首次作答是否答对。
  final SettledCallback onSettled;

  static PhysicsSettleScope? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PhysicsSettleScope>();

  @override
  bool updateShouldNotify(PhysicsSettleScope old) => false;
}
