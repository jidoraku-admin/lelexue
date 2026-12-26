import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/dialogue_play_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// EN-T-467：对话摆演接共通字幕；台词没听满两遍不显示原文。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('对话摆演：台词用共通字幕，听满两遍前不显示原文', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: DialoguePlayPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    final cap = find.byType(AudioCaption);
    for (var i = 0; i < 40 && cap.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(cap, findsOneWidget);
    expect(find.byKey(const ValueKey('dialogue-play-line')), findsNothing);
    expect(find.text('看字'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('dialogue-play-listen')));
    await tester.pump();
    expect(find.text('看字'), findsOneWidget);
  });
}
