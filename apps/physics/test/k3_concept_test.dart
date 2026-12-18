import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/p4_frame_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ch01_fixture.dart';

void main() {
  testWidgets('P4 可打开 K3 讲解动画，跳过后仍可作答', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: P4FramePage(questions: p4FrameQuestions, source: p4PageSource),
      ),
    );
    await t.tap(find.byKey(const Key('concept-k3-open')));
    await t.pump();
    expect(find.text('占位 K3-S0'), findsOneWidget);
    await t.tap(find.byKey(const Key('concept-skip')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('第 1 /'), findsOneWidget);
  });
}
