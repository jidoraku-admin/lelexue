import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/sort_box_page.dart';
import 'package:lelexue_english/ui/spell_spot_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show Mascot;

/// EN-T-400：找拼写错、听词收进盒子走到结算页，能看到乐乐、星级、下一步。
const _unit = 'assets/data/pep/unit4.json';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 25; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (find.byType(Text).evaluate().length > 1) break;
  }
}

Finder _keyed(String prefix) => find.byWidgetPredicate((w) {
  final k = w.key;
  return k is ValueKey<String> && k.value.startsWith(prefix);
});

void _expectSettlement(Finder result) {
  expect(result, findsOneWidget);
  expect(find.byType(Mascot), findsOneWidget);
  expect(find.byIcon(Icons.star_rounded), findsWidgets);
  expect(find.textContaining('一组'), findsOneWidget);
  expect(find.text('回到课'), findsOneWidget);
  expect(find.text('这一局学到了什么'), findsOneWidget);
}

void main() {
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  testWidgets('找拼写错：走到统一结算页', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: SpellSpotPage(assetPath: _unit)),
    );
    await _settle(tester);
    final result = find.byKey(const ValueKey('spell-spot-result'));
    final next = find.byKey(const ValueKey('spell-spot-next'));
    for (var g = 0; g < 200 && result.evaluate().isEmpty; g++) {
      if (next.evaluate().isNotEmpty) {
        await tester.tap(next, warnIfMissed: false);
        await tester.pump();
        continue;
      }
      for (var i = 0; i < 12 && next.evaluate().isEmpty; i++) {
        final opts = _keyed('spell-spot-opt-');
        if (opts.evaluate().isNotEmpty) {
          for (var k = 0; k < opts.evaluate().length; k++) {
            await tester.tap(opts.at(k), warnIfMissed: false);
            await tester.pump();
            if (next.evaluate().isNotEmpty) break;
          }
          break;
        }
        final letter = find.byKey(ValueKey('spell-spot-letter-$i'));
        if (letter.evaluate().isEmpty) break;
        await tester.tap(letter, warnIfMissed: false);
        await tester.pump();
      }
    }
    _expectSettlement(result);
  });

  testWidgets('听词收进盒子：走到统一结算页', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: SortBoxPage(assetPath: _unit)),
    );
    await _settle(tester);
    final result = find.byKey(const ValueKey('sort-box-result'));
    for (var g = 0; g < 200 && result.evaluate().isEmpty; g++) {
      final items = _keyed('sort-box-item-');
      for (var i = 0; i < items.evaluate().length; i++) {
        await tester.tap(items.at(i), warnIfMissed: false);
        await tester.pump();
        if (result.evaluate().isNotEmpty) break;
      }
    }
    _expectSettlement(result);
  });
}
