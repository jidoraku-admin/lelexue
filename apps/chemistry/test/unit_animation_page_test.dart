import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_catalog.dart';
import 'package:lelexue_chemistry/slices/unit_animation/unit_animation_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

// C-IN-81 ②：看动画播完点「完成」进统一结算页（决定 0094：组件测试 + golden）。
void main() {
  testWidgets('看动画点「完成」进统一结算页并留 golden', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final spec = chemistryCatalog.animations[2]!;
    await tester.pumpWidget(MaterialApp(home: UnitAnimationPage(spec: spec)));
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.byKey(const Key('unit-anim-next')));
      await tester.pump();
    }
    expect(find.byKey(const Key('chem-settlement')), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('unit-anim-done')));
    await tester.tap(find.byKey(const Key('unit-anim-done')));
    await tester.pump();
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.text('完成，回到课'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/unit_animation_settlement.png'),
    );
  });
}
