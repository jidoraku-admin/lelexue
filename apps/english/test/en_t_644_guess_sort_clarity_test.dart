import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/guess_sort_adapter.dart';
import 'package:lelexue_english/ui/guess_sort_page.dart';
import 'package:material_ui/material_ui.dart';

// EN-T-644：分拣篮把有争议的归类改成课本里没有歧义的分法，页面给词配插画、
// 把放对的词留在篮子里，一次放对连续两个出「连对」提示。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());
  final json = jsonDecode(
    File('assets/data/pep/guess_sort.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('歧义词不再放进有争议的篮子', () {
    final u3 = sortSetsFromJson(json, 'unit3');
    expect(u3[1].groups.map((g) => g.label), ['小小的', '大大的']);
    expect(u3[2].groups.first.label, contains('长长'));
    expect(u3.expand((s) => s.items).where((i) => i.word == 'fox'), isEmpty);
    final u4 = sortSetsFromJson(json, 'unit4');
    expect(
      u4.expand((s) => s.groups).any((g) => g.label.contains('会长大')),
      isFalse,
    );
    expect(u4.any((s) => s.title.contains('会长大')), isFalse);
    final u6 = sortSetsFromJson(json, 'unit6');
    expect(u6.first.items.where((i) => i.word == "o'clock"), isEmpty);
  });

  for (final n in [3, 4, 6]) {
    testWidgets('unit$n：玩到结算，放对的词留在篮子里，连对有提示', (t) async {
      t.view.physicalSize = const Size(390, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: GuessSortPage(assetPath: 'assets/data/pep/unit$n.json'),
        ),
      );
      final result = find.byKey(const ValueKey('guess-sort-result'));
      final next = find.byKey(const ValueKey('guess-sort-next'));
      var sawBasketWord = false;
      var sawStreak = false;
      for (var g = 0; g < 400 && result.evaluate().isEmpty; g++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await t.pump(const Duration(milliseconds: 50));
        if (next.evaluate().isNotEmpty) {
          await t.tap(next, warnIfMissed: false);
          await t.pump();
          continue;
        }
        final baskets = find.byWidgetPredicate(
          (w) =>
              w.key is ValueKey &&
              '${(w.key as ValueKey).value}'.startsWith('guess-sort-basket-'),
        );
        for (var i = 0; i < baskets.evaluate().length; i++) {
          await t.tap(baskets.at(i), warnIfMissed: false);
          await t.pump();
          final inWord = find.byWidgetPredicate(
            (w) =>
                w.key is ValueKey &&
                '${(w.key as ValueKey).value}'.startsWith('guess-sort-in-'),
          );
          if (inWord.evaluate().isNotEmpty) sawBasketWord = true;
          final note = find.byKey(const ValueKey('guess-sort-notice'));
          if (note.evaluate().isNotEmpty &&
              (t.widget<Text>(note).data ?? '').startsWith('连对')) {
            sawStreak = true;
          }
          if (next.evaluate().isNotEmpty) break;
        }
      }
      expect(result, findsOneWidget);
      expect(sawBasketWord, isTrue);
      expect(sawStreak, isTrue);
      expect(t.takeException(), isNull);
    });
  }
}
