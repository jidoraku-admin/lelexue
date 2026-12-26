import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/exam_hall_page.dart';
import 'package:material_ui/material_ui.dart';

// EN-T-533：考场切磋前两式没有「听不清？看文字」（只在第 3 式听音摆放出现）。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  testWidgets('考场切磋第 1 式没有看文字按钮', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ExamHallPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const ValueKey('exam-hall-listen')), findsOneWidget);
    expect(find.byKey(const ValueKey('exam-hall-show-text')), findsNothing);
  });
}
