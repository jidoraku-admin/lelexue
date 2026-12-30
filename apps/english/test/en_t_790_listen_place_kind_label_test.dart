import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/en_drag_build_view.dart';
import 'package:lelexue_english/ui/listen_place_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-790：听音摆放的提示语和声音一致——整句题写「听句子」，单词题写「听单词」。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('提示语按题型写「句子」或「单词」，不写笼统的「指令」', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: ListenPlacePage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    final view = find.byType(EnBuildView);
    for (var i = 0; i < 40 && view.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 500));
    final sentence = find.text('再听一遍句子').evaluate().isNotEmpty;
    final word = find.text('再听一遍单词').evaluate().isNotEmpty;
    expect(sentence != word, isTrue, reason: '必须恰好是其中一种');
    final kind = sentence ? '句子' : '单词';
    expect(find.textContaining('听$kind：拿一张牌'), findsOneWidget);
    expect(find.text('再听一遍'), findsNothing);
  });
}
