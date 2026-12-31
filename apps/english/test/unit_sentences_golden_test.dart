import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// EN-T-453：决定 0094 验收口径——单元页「已学 N / M 课」与重点句型页的 golden。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    final tag = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets('单元页与重点句型页 $tag', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(
          home: LessonListPage(assetPath: 'assets/data/pep/unit1.json'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('已完成 0 / 3 课'), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/unit_page_learned_$tag.png'),
      );
      final open = find.byKey(const ValueKey<String>('open-unit-sentences'));
      await tester.scrollUntilVisible(
        open,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(open);
      await tester.pumpAndSettle();
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('sentence-0')), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/unit_sentences_$tag.png'),
      );
    });
  }
}
