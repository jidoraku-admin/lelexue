import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/settle_scope.dart';
import 'package:lelexue_physics/physics_settlement.dart';
import 'package:lelexue_physics/templates/t3_gauge/t3_gauge_page.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-153：量具读数台等玩法打完进统一结算页，并上报掌握事件与进度。
import 'support/gauge_play.dart';

void main() {
  testWidgets('量具读数台打完出现结算页，并通知外层上报', (tester) async {
    tester.view.physicalSize = const Size(390, 4000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    List<bool>? got;
    await tester.pumpWidget(
      MaterialApp(
        home: PhysicsSettleScope(
          onSettled: (r) => got = r,
          child: const T3GaugePage(),
        ),
      ),
    );
    for (
      var i = 0;
      i < 20 && find.byKey(const Key('t3-ruler')).evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
    await playGauge(tester);
    expect(find.byType(PhysicsSettlement), findsOneWidget);
    await tester.pump();
    expect(got, isNotNull);
    expect(got!.length, 5);
  });
}
