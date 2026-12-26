import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  test('倾角随重量差渐进变化，平衡回正', () {
    expect(balanceTiltAngle(5, 5), 0);
    expect(balanceTiltAngle(0, 0), 0);
    final a = balanceTiltAngle(6, 5);
    final b = balanceTiltAngle(8, 5);
    final c = balanceTiltAngle(20, 5);
    expect(a, greaterThan(0));
    expect(b, greaterThan(a));
    expect(c, greaterThan(b));
    expect(c, lessThanOrEqualTo(0.35));
    expect(balanceTiltAngle(5, 8), closeTo(-b, 1e-9));
  });

  testWidgets('平衡时显示提示，不平衡不显示', (t) async {
    Widget app(num l, num r) =>
        MaterialApp(home: Scaffold(body: BalanceScale(left: l, right: r)));
    await t.pumpWidget(app(5, 3));
    expect(find.byKey(const Key('balance-scale-hint')), findsNothing);
    await t.pumpWidget(app(5, 5));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('balance-scale-hint')), findsOneWidget);
  });

  testWidgets('S-76-d：天平状态进语义树', (tester) async {
    final h = tester.ensureSemantics();
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: BalanceScale(left: 5, right: 3))));
    expect(find.bySemanticsLabel('天平：左盘更重'), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: BalanceScale(left: 3, right: 3))));
    expect(find.bySemanticsLabel('天平：两盘一样重'), findsOneWidget);
    h.dispose();
  });
}
