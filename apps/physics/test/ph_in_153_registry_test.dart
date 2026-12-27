// PH-IN-153：逐入口检查。注册表里每个玩法入口包上 PhysicsSettleScope 后都能正常打开、不抛异常；
// 能自动打通的入口（量具读数台）另见 ph_in_153_settle_entry_test.dart，打完断言结算页与 mastery 上报。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/settle_scope.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final registry = pageRegistryForTest;
  test('注册表有玩法入口', () => expect(registry.length, greaterThan(30)));
  for (final e in registry.entries) {
    testWidgets('入口 ${e.key}：包上结算 scope 能打开', (tester) async {
      tester.view.physicalSize = const Size(390, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: PhysicsSettleScope(onSettled: (_) {}, child: e.value()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.byType(PhysicsSettleScope), findsOneWidget);
    });
  }
}
