import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/p2_speed_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ch01_fixture.dart';

// PH-IN-81⑨：「看斜面测速」弹层换成真演示后的截图（决定 0094）。390 宽，点开后看到斜面与小车。
void main() {
  testWidgets('PH-IN-81⑨ 看斜面测速：真演示弹层（golden 截图）', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 780 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: P2SpeedPage(questions: p2SpeedQuestions, texts: ch01.p2Texts),
      ),
    );
    await tester.tap(find.byKey(const Key('concept-k6-open')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('concept-skip')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_81_incline_demo.png'),
    );
  });
}
