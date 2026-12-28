import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/spell_spot_adapter.dart';
import 'package:lelexue_english/domain/spell_spot_round.dart';
import 'package:lelexue_english/ui/spell_spot_page.dart';
import 'package:material_ui/material_ui.dart';

// EN-T-708：找拼写错加一种玩法——每局随机两题换成「三种拼法选哪个拼对了」。
void main() {
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  for (var u = 1; u <= 6; u++) {
    test('unit$u：三个拼法里只有一个正确，错形不是真词', () {
      final data = jsonDecode(
        File('assets/data/pep/unit$u.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      for (var seed = 0; seed < 30; seed++) {
        for (final it in spellSpotItemsFromJson(data, seed: seed)!) {
          final f = it.pickForms;
          expect(f.length, inInclusiveRange(2, 3), reason: it.word);
          expect(f.toSet().length, f.length, reason: it.word);
          expect(f.where((x) => x == it.word).length, 1, reason: it.word);
          expect(f, contains(it.shown), reason: it.word);
          for (final x in f) {
            if (x == it.word) continue;
            expect(spellSpotIsWordForm(x), isFalse, reason: '${it.word}→$x');
          }
        }
      }
    });
  }

  test('一局 8 题里恰有 2 题是三选一：位置随种子变化、不相邻、不在第 1 题', () {
    final data = jsonDecode(
      File('assets/data/pep/unit4.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final seen = <String>{};
    for (var seed = 1; seed < 60; seed++) {
      final r = SpellSpotRound(
        items: spellSpotItemsFromJson(data, seed: seed)!,
        questions: 8,
        seed: seed,
      );
      final at = [
        for (var i = 0; i < 8; i++)
          if (r.isPickAt(i)) i,
      ];
      expect(at.length, 2, reason: 'seed $seed');
      expect(at.first, greaterThan(0), reason: 'seed $seed');
      expect(at.last - at.first, greaterThan(1), reason: 'seed $seed');
      seen.add(at.join(','));
    }
    expect(seen.length, greaterThan(3), reason: '位置不能总是同一种');
    final short = SpellSpotRound(
      items: spellSpotItemsFromJson(data, seed: 3)!,
      questions: 5,
      seed: 3,
    );
    expect(
      [for (var i = 0; i < 5; i++) short.isPickAt(i)].any((b) => b),
      false,
    );
  });

  testWidgets('整局走到结算：恰有 2 题是三选一，选错出提示、选对前进', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SpellSpotPage(assetPath: 'assets/data/pep/unit4.json', seed: 5),
      ),
    );
    for (var i = 0; i < 25; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      if (find.byType(Text).evaluate().length > 1) break;
    }
    Finder keyed(String p) => find.byWidgetPredicate((w) {
      final k = w.key;
      return k is ValueKey<String> && k.value.startsWith(p);
    });
    final data = jsonDecode(
      File('assets/data/pep/unit4.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final words = {
      for (final it in spellSpotItemsFromJson(data, seed: 5)!) it.word,
    };
    final result = find.byKey(const ValueKey('spell-spot-result'));
    final next = find.byKey(const ValueKey('spell-spot-next'));
    var picks = 0;
    for (var g = 0; g < 200 && result.evaluate().isEmpty; g++) {
      if (next.evaluate().isNotEmpty) {
        await tester.tap(next, warnIfMissed: false);
        await tester.pump();
        continue;
      }
      final pk = keyed('spell-spot-opt-pick-');
      if (pk.evaluate().isNotEmpty) {
        picks++;
        // 先点一个错的：出提示、不前进
        final all = pk
            .evaluate()
            .map((e) => (e.widget.key as ValueKey<String>).value.substring(20))
            .toList();
        final wrong = all.firstWhere((f) => !words.contains(f));
        await tester.tap(
          find.byKey(ValueKey('spell-spot-opt-pick-$wrong')),
          warnIfMissed: false,
        );
        await tester.pump();
        expect(find.byKey(const ValueKey('spell-spot-notice')), findsOneWidget);
        expect(next.evaluate().isEmpty, isTrue);
        final right = all.firstWhere(words.contains);
        await tester.tap(
          find.byKey(ValueKey('spell-spot-opt-pick-$right')),
          warnIfMissed: false,
        );
        await tester.pump();
        expect(next, findsOneWidget);
        continue;
      }
      final opts = keyed('spell-spot-opt-');
      if (opts.evaluate().isNotEmpty) {
        for (var k = 0; k < opts.evaluate().length; k++) {
          await tester.tap(opts.at(k), warnIfMissed: false);
          await tester.pump();
          if (next.evaluate().isNotEmpty) break;
        }
        continue;
      }
      for (var i = 0; i < 12 && next.evaluate().isEmpty; i++) {
        final letter = find.byKey(ValueKey('spell-spot-letter-$i'));
        if (letter.evaluate().isEmpty) break;
        await tester.tap(letter, warnIfMissed: false);
        await tester.pump();
        if (keyed('spell-spot-opt-').evaluate().isNotEmpty) break;
      }
    }
    expect(result, findsOneWidget);
    expect(picks, 2);
    expect(tester.takeException(), isNull);
  });
}
