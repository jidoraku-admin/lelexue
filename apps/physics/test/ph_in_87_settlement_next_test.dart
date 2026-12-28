import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/p3_uniform_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ch01_fixture.dart';

// PH-IN-87②：匀速统一页结算按钮写「下一步」，不再是「返回观测区」或「返回」。
void main() {
  testWidgets('PH-IN-87 匀速结算页按钮为「下一步」', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 780 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: P3UniformPage(questions: p3UniformQuestions, source: p3PageSource),
      ),
    );
    for (var k = 0; k < p3UniformQuestions.length; k++) {
      final n = p3UniformQuestions[k].cumulativeM.length;
      for (var i = 1; i < n; i++) {
        await tester.ensureVisible(find.byKey(Key('p3-seg-$i')));
        await tester.tap(find.byKey(Key('p3-seg-$i')));
        await tester.pump();
      }
      await tester.ensureVisible(find.byKey(const Key('p3-uniform')));
      await tester.tap(find.byKey(const Key('p3-uniform')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('p3-next')));
      await tester.tap(find.byKey(const Key('p3-next')));
      await tester.pump();
    }
    expect(find.text('下一步'), findsWidgets);
    expect(find.text('返回观测区'), findsNothing);
    expect(find.text('返回'), findsNothing);
  });
}
