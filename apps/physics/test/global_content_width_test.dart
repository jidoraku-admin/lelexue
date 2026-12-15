import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/physics_assets.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<double> widthAt(WidgetTester tester, double w) async {
    tester.view.physicalSize = Size(w, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: withPhysicsAssets(
          const Scaffold(body: SizedBox.expand(key: Key('c'))),
        ),
      ),
    );
    return tester.getSize(find.byKey(const Key('c'))).width;
  }

  testWidgets('宽屏内容区最大 840 并居中', (tester) async {
    expect(await widthAt(tester, 1280), 840);
    final left = tester.getTopLeft(find.byKey(const Key('c'))).dx;
    expect(left, (1280 - 840) / 2);
  });

  testWidgets('窄屏不受限', (tester) async {
    expect(await widthAt(tester, 360), 360);
    expect(await widthAt(tester, 390), 390);
  });
}
