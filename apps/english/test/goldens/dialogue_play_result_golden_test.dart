import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/dialogue_play_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-400：对话摆演结算页 golden（决定 0094）——演完一组后出统一结算页，
/// 图里有乐乐、星级、学到了什么、再演一组/回到课。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('对话摆演：演到结算页并截图', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 900);
    await tester.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: DialoguePlayPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    final line = find.byKey(const ValueKey('dialogue-play-audio-caption'));
    for (var i = 0; i < 40 && line.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    final done = find.byKey(const ValueKey('dialogue-play-result'));
    final next = find.byKey(const ValueKey('dialogue-play-next'));
    for (var n = 0; n < 300 && done.evaluate().isEmpty; n++) {
      if (next.evaluate().isNotEmpty) {
        await tester.tap(next);
      } else {
        for (var c = 0; c < 4; c++) {
          final choice = find.byKey(ValueKey('dialogue-play-choice-$c'));
          if (choice.evaluate().isNotEmpty) {
            await tester.tap(choice);
            await tester.pump(const Duration(milliseconds: 100));
            if (next.evaluate().isNotEmpty) break;
          }
        }
      }
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.pump(const Duration(seconds: 2));
    expect(done, findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('dialogue_play_result.png'),
    );
  });
}
