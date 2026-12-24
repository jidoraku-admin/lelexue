import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/p2_speed_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ch01_fixture.dart';

void main() {
  testWidgets('P2 可打开 K6 斜面测速动画，跳过后仍可作答', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: P2SpeedPage(questions: p2SpeedQuestions, texts: ch01.p2Texts),
      ),
    );
    await t.tap(find.byKey(const Key('concept-k6-open')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('learn-sim')), findsOneWidget);
    await t.tap(find.byKey(const Key('concept-skip')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('第 1 /'), findsOneWidget);
    expect(find.byKey(const Key('p2-answer')), findsOneWidget);
  });
}
