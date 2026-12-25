// MA-103③：角卡拼搭画成真扇形角（直角卡 90°、半直角卡 45°），决定 0094：截图 = golden。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/angle_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('角卡：1 直角 + 1 半直角 = 135° 扇形', (t) async {
    t.view.physicalSize = const Size(420, 180);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnglePreview(rightCards: 1, halfCards: 1),
                AnglePreview(rightCards: 2, halfCards: 0),
              ],
            ),
          ),
        ),
      ),
    );
    await t.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma103_angle_sectors.png'),
    );
  });
}
