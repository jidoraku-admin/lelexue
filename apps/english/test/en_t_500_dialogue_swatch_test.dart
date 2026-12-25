import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/dialogue_play_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-500：U5 对话摆演问 What colour is it? 时对话上方有颜色色块。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());
  testWidgets('U5 对话摆演：颜色问句出色块', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: DialoguePlayPage(assetPath: 'assets/data/pep/unit5.json', lesson: 1),
      ),
    );
    final line = find.byKey(const ValueKey('dialogue-play-line'));
    for (var i = 0; i < 40 && line.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(line, findsOneWidget);
    expect(find.textContaining('What colour is it?'), findsOneWidget);
    expect(find.byKey(const ValueKey('dialogue-play-swatch')), findsOneWidget);
  });
}
