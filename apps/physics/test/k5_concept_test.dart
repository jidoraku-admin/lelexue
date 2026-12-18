import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/p3_uniform_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ch01_fixture.dart';

void main() {
  testWidgets('P3 可打开 K5 讲解动画，跳过后仍可作答', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: P3UniformPage(
          questions: p3UniformQuestions,
          source: p3PageSource,
        ),
      ),
    );
    await t.tap(find.byKey(const Key('concept-k5-open')));
    await t.pump();
    expect(find.byKey(const Key('concept-skip')), findsOneWidget);
    await t.tap(find.byKey(const Key('concept-skip')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('第 1 /'), findsOneWidget);
    expect(find.byKey(const Key('p3-uniform')), findsOneWidget);
  });
}
