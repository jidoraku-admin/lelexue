import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/triple_clear_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show Mascot;

bool _isKey(Widget w, String p) {
  final k = w.key;
  return k is ValueKey<String> && k.value.startsWith(p);
}

/// EN-T-400：三合一消除走到结算页，能看到乐乐、星级、下一步，学到的词点开看释义。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());
  testWidgets('三合一消除：走到统一结算页', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TripleClearPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    for (var i = 0; i < 25; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      if (find.byType(Text).evaluate().length > 1) break;
    }
    final result = find.byKey(const ValueKey('triple-clear-result'));
    for (var n = 0; n < 300 && result.evaluate().isEmpty; n++) {
      final cards = find.byWidgetPredicate(
        (w) => _isKey(w, 'triple-clear-card-'),
      );
      final tray = find.byWidgetPredicate(
        (w) => _isKey(w, 'triple-clear-tray-'),
      );
      if (tray.evaluate().length >= 6) {
        await tester.tap(tray.last, warnIfMissed: false);
        await tester.pump();
      }
      final count = cards.evaluate().length;
      if (count == 0) continue;
      await tester.tap(cards.at(n % count), warnIfMissed: false);
      await tester.pump();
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
