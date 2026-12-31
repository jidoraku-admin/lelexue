import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/fish_food_page.dart';
import 'package:lelexue_english/ui/guess_sort_page.dart';
import 'package:lelexue_english/ui/match_clear_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show Mascot;

/// EN-T-400：捞食材、猜词分类、消消乐走到结算页，能看到乐乐、星级、下一步。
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

void _expectSettlement(Finder result, {String again = '一组'}) {
  expect(result, findsOneWidget);
  expect(find.byType(Mascot), findsOneWidget);
  expect(find.byIcon(Icons.star_rounded), findsWidgets);
  expect(find.textContaining(again), findsOneWidget);
  expect(find.text('回到课'), findsOneWidget);
  expect(find.text('这一局学到了什么'), findsOneWidget);
}

void main() {
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  testWidgets('捞食材：走到统一结算页', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: FishFoodPage(assetPath: _unit)),
    );
    await _settle(tester);
    final result = find.byKey(const ValueKey('fish-food-result'));
    for (var g = 0; g < 200 && result.evaluate().isEmpty; g++) {
      final items = _keyed('fish-food-item-');
      for (var i = 0; i < items.evaluate().length; i++) {
        await tester.tap(items.at(i), warnIfMissed: false);
        await tester.pump();
        if (result.evaluate().isNotEmpty) break;
      }
    }
    _expectSettlement(result, again: '一组');
  });

  testWidgets('猜词分类：走到统一结算页', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: GuessSortPage(assetPath: _unit)),
    );
    await _settle(tester);
    final result = find.byKey(const ValueKey('guess-sort-result'));
    final next = find.byKey(const ValueKey('guess-sort-next'));
    for (var g = 0; g < 300 && result.evaluate().isEmpty; g++) {
      if (next.evaluate().isNotEmpty) {
        await tester.tap(next, warnIfMissed: false);
        await tester.pump();
        continue;
      }
      final baskets = _keyed('guess-sort-basket-');
      for (var i = 0; i < baskets.evaluate().length; i++) {
        await tester.tap(baskets.at(i), warnIfMissed: false);
        await tester.pump();
        if (next.evaluate().isNotEmpty) break;
      }
    }
    _expectSettlement(result);
  });

  testWidgets('消消乐：走到统一结算页', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: MatchClearPage(assetPath: _unit)),
    );
    await _settle(tester);
    final result = find.byKey(const ValueKey('match-clear-result'));
    for (var g = 0; g < 200 && result.evaluate().isEmpty; g++) {
      final cards = _keyed('match-clear-card-');
      if (cards.evaluate().isEmpty) break;
      final n = cards.evaluate().length;
      for (var j = 1; j < n && result.evaluate().isEmpty; j++) {
        await tester.tap(cards.first, warnIfMissed: false);
        await tester.pump();
        await tester.tap(cards.at(j), warnIfMissed: false);
        await tester.pump();
        if (cards.evaluate().length < n) break;
      }
    }
    _expectSettlement(result, again: '一组');
  });
}
