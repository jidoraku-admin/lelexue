import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:lelexue_english/ui/english_settlement.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/match_clear_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-325：消除配对（R6）冒烟——390、1280 宽能打开、不空白，
/// 用单元数据逐对消除能玩到结算页并显示结果。
const _unit = 'assets/data/pep/unit1.json';
const _prefix = 'match-clear-card-';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 25; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (find.byType(Text).evaluate().length > 1) break;
  }
}

List<int> _cards() {
  final ids = <int>[];
  final found = find.byWidgetPredicate((w) {
    final k = w.key;
    return k is ValueKey<String> && k.value.startsWith(_prefix);
  });
  for (final e in found.evaluate()) {
    final k = e.widget.key! as ValueKey<String>;
    ids.add(int.parse(k.value.substring(_prefix.length)));
  }
  return ids;
}

void main() {
  setUp(() => (rootBundle as CachingAssetBundle).clear());
  for (final width in [390.0, 1280.0]) {
    testWidgets('消除配对：${width.toInt()} 宽能打开、玩到结算页', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(home: MatchClearPage(assetPath: _unit)),
      );
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(_cards(), isNotEmpty, reason: '整屏空白：没有棋盘牌');
      // 牌面字必须有明确的深色，不能随主题变成白字。
      final first = find.descendant(
        of: find.byKey(ValueKey('$_prefix${_cards().first}')),
        matching: find.byType(Text),
      );
      final t = tester.widget<Text>(first);
      expect(t.data, isNotEmpty);
      expect(t.style?.color, const Color(0xFF1A1A1A));
      // 窄屏不能被截成「…」：不用 ellipsis，且整词在格内可见（缩放而非截断）。
      expect(t.overflow, isNot(TextOverflow.ellipsis));
      expect(
        find.descendant(
          of: find.byKey(ValueKey('$_prefix${_cards().first}')),
          matching: find.byType(FittedBox),
        ),
        findsOneWidget,
        reason: '牌面字必须随格宽缩放，不能被截成空圆',
      );

      final result = find.byKey(const ValueKey('match-clear-result'));
      var guard = 0;
      while (result.evaluate().isEmpty && guard++ < 200) {
        final cards = _cards();
        if (cards.isEmpty) break;
        final a = cards.first;
        for (final b in cards.skip(1)) {
          await tester.tap(find.byKey(ValueKey('$_prefix$a')));
          await tester.pump();
          await tester.tap(find.byKey(ValueKey('$_prefix$b')));
          await tester.pump();
          if (find.byKey(ValueKey('$_prefix$a')).evaluate().isEmpty) break;
        }
      }
      expect(tester.takeException(), isNull);
      expect(result, findsOneWidget);
      expect(find.textContaining('一组'), findsWidgets); // 再练一组 / 再玩一组（按是否到 1★）
      expect(find.textContaining('配成一对'), findsNothing);
    });
  }

  testWidgets('EN-T-802：嵌入玩完把每个词的首答结果交给外层', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    GameOutcome? outcome;
    await tester.pumpWidget(
      MaterialApp(
        home: MatchClearPage(assetPath: _unit, onFinished: (o) => outcome = o),
      ),
    );
    await _settle(tester);
    var guard = 0;
    while (outcome == null && guard++ < 200) {
      final cards = _cards();
      if (cards.isEmpty) break;
      final a = cards.first;
      for (final b in cards.skip(1)) {
        await tester.tap(find.byKey(ValueKey('$_prefix$a')));
        await tester.pump();
        await tester.tap(find.byKey(ValueKey('$_prefix$b')));
        await tester.pump();
        if (find.byKey(ValueKey('$_prefix$a')).evaluate().isEmpty) break;
      }
    }
    await tester.pump(const Duration(seconds: 1));
    expect(outcome, isNotNull);
    expect(outcome!.items, isNotEmpty);
    expect(
      outcome!.items.where((e) => e.firstTry).length,
      outcome!.firstTryCorrect,
    );
  });
}
