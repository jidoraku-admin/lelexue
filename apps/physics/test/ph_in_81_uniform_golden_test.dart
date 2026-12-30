import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/p3_uniform_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ch01_fixture.dart';

// PH-IN-81⑤：判断匀速与变速页截图（决定 0094）。390 宽，逐段描点画 s-t 图，描完后选「匀速」。
void main() {
  testWidgets('PH-IN-81⑤ 判断匀速与变速：描点成 s-t 图后判断（golden 截图）', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 780 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: P3UniformPage(
          questions: p3UniformQuestions,
          source: p3PageSource,
        ),
      ),
    );
    final n = p3UniformQuestions.first.cumulativeM.length;
    for (var i = 1; i < n - 1; i++) {
      await tester.ensureVisible(find.byKey(Key('p3-seg-$i')));
      await tester.tap(find.byKey(Key('p3-seg-$i')));
      await tester.pump();
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_81_uniform_partial.png'),
    );
    await tester.tap(find.byKey(Key('p3-seg-${n - 1}')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('p3-uniform')));
    await tester.tap(find.byKey(const Key('p3-uniform')));
    await tester.pump();
    expect(find.byKey(const Key('p3-next')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_81_uniform_answered.png'),
    );
  });
}
