import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/crossword_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show Mascot;

/// EN-T-400：交叉填字走到结算页，能看到乐乐、星级、下一步，学到的词点开看释义。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('交叉填字：走到统一结算页', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: CrosswordPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.pumpAndSettle();
    final result = find.byKey(const ValueKey('crossword-result'));
    // 错字母只提示：把字母盘逐个点一遍，对的会被填进去，反复直到拼完。
    for (var g = 0; g < 600 && result.evaluate().isEmpty; g++) {
      final keys = find
          .byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith(
                  'crossword-letter-',
                ),
          )
          .evaluate()
          .map((e) => e.widget.key!)
          .toList();
      for (final k in keys) {
        if (result.evaluate().isNotEmpty) break;
        await tester.ensureVisible(find.byKey(k));
        await tester.tap(find.byKey(k), warnIfMissed: false);
        await tester.pump();
      }
    }
    expect(result, findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsWidgets);
    expect(find.text('下一步'), findsOneWidget); // EN-T-682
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
