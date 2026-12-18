import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/p2_speed_page.dart';

import 'support/ch01_fixture.dart';

void main() {
  testWidgets('P2 可打开 K4 讲解动画、跳过后仍停留在第 1 题', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: P2SpeedPage(questions: p2SpeedQuestions, texts: ch01.p2Texts),
      ),
    );
    await t.tap(find.byKey(const Key('concept-k4-open')));
    await t.pump();
    expect(find.text('占位 K4-S0'), findsOneWidget);
    await t.tap(find.byKey(const Key('concept-skip')));
    await t.pumpAndSettle();
    expect(find.textContaining('第 1 /'), findsOneWidget);
  });

  testWidgets('K4 播完后自动关闭弹层', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: P2SpeedPage(questions: p2SpeedQuestions, texts: ch01.p2Texts),
      ),
    );
    await t.tap(find.byKey(const Key('concept-k4-open')));
    await t.pump();
    await t.pump(const Duration(seconds: 60));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('concept-skip')), findsNothing);
  });
}
