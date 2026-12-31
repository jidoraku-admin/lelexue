import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/fragment_word_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show Mascot;

/// EN-T-400：碎片拼词走到结算页，能看到乐乐、星级、下一步，学到的词点开看释义。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('碎片拼词：走到统一结算页', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: FragmentWordPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.pumpAndSettle();
    final result = find.byKey(const ValueKey('fragment-word-result'));
    for (var g = 0; g < 400 && result.evaluate().isEmpty; g++) {
      for (var i = 0; i < 30 && result.evaluate().isEmpty; i++) {
        final chip = find.byKey(ValueKey('fragment-chip-$i'));
        if (chip.evaluate().isEmpty) continue;
        await tester.tap(chip, warnIfMissed: false);
        await tester.pump();
      }
    }
    expect(result, findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsWidgets);
    expect(find.textContaining('一组'), findsOneWidget);
    expect(find.text('回到课'), findsOneWidget);
    expect(find.text('这一局学到了什么'), findsOneWidget);
    await tester.ensureVisible(find.text('点开看').first);
    await tester.pump();
    await tester.tap(find.text('点开看').first);
    await tester.pump();
    expect(find.text('收起'), findsOneWidget);
  });
}
