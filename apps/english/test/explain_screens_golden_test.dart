import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/explain_page.dart';
import 'package:lelexue_english/ui/explain_screens.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-451：决定 0094 验收口径——「学」页三屏（是什么、为什么、演示）golden 图。
void main() {
  for (final (name, size) in [
    ('phone', const Size(390, 844)),
    ('web', const Size(1280, 800)),
  ]) {
    testWidgets('学页讲明白三屏配图与喇叭 golden（$name）', (tester) async {
      final lesson = (await tester.runAsync(
        () => loadExplainLesson('Unit 1', 1),
      ))!;
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            body: SingleChildScrollView(
              child: EnglishExplainScreens(
                lesson: lesson,
                speak: (t) async {},
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      for (final k in ['是什么', '为什么', '演示']) {
        expect(find.byKey(Key('explainVisual-$k')), findsOneWidget);
        expect(find.byKey(Key('explainSpeaker-$k')), findsOneWidget);
      }
      await expectLater(
        find.byType(EnglishExplainScreens),
        matchesGoldenFile('goldens/explain_screens_$name.png'),
      );
    });
  }
}
