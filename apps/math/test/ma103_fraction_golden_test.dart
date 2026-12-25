// MA-103④：分块拼分数画出圆饼与长条，格数与分母一致、已放的份涂色（决定 0094：截图 = golden）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/fraction_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('分块：圆饼 3/4 与长条 2/5', (t) async {
    t.view.physicalSize = const Size(390, 300);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FractionPie(parts: 4, filled: 3),
                SizedBox(height: 16),
                FractionPie(parts: 5, filled: 2, bar: true),
              ],
            ),
          ),
        ),
      ),
    );
    await t.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma103_fraction_shapes.png'),
    );
  });
}
