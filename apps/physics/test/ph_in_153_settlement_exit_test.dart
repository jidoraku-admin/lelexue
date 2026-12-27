// PH-IN-153：所有玩法共用的结算出口。PhysicsSettlement 做完一组进入结算页时通知外层 scope，
// 中途退出（completed=false）不通知；没有 scope 时不报错。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/settle_scope.dart';
import 'package:lelexue_physics/physics_settlement.dart';
import 'package:material_ui/material_ui.dart';

Future<List<List<bool>>> _pump(
  WidgetTester tester, {
  required bool completed,
  bool withScope = true,
}) async {
  tester.view.physicalSize = const Size(390, 1800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final got = <List<bool>>[];
  Widget w = PhysicsSettlement(
    results: const [true, false],
    completed: completed,
  );
  if (withScope) w = PhysicsSettleScope(onSettled: got.add, child: w);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: w)));
  await tester.pump(const Duration(milliseconds: 300));
  return got;
}

void main() {
  testWidgets('做完一组：出现结算页并通知一次', (tester) async {
    final got = await _pump(tester, completed: true);
    expect(find.byType(PhysicsSettlement), findsOneWidget);
    expect(got, [
      [true, false],
    ]);
  });
  testWidgets('中途退出：不通知', (tester) async {
    final got = await _pump(tester, completed: false);
    expect(got, isEmpty);
  });
  testWidgets('没有外层 scope：不报错', (tester) async {
    await _pump(tester, completed: true, withScope: false);
    expect(tester.takeException(), isNull);
  });
}
