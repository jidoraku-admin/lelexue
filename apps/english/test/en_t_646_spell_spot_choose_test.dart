import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/spell_spot_adapter.dart';
import 'package:lelexue_english/ui/spell_spot_page.dart';
import 'package:material_ui/material_ui.dart';

// EN-T-646：找拼写错——不再出现「错成另一个真单词」的题；找到错字母后要再从三个字母里选出正确的。
void main() {
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  test('六个单元、多个种子：错形都不是另一个真单词', () {
    for (var u = 1; u <= 6; u++) {
      final data = jsonDecode(
        File('assets/data/pep/unit$u.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      for (var seed = 0; seed < 60; seed++) {
        for (final it in spellSpotItemsFromJson(data, seed: seed)!) {
          expect(
            spellSpotRealWords.contains(it.shown),
            isFalse,
            reason: 'U$u ${it.word} → ${it.shown}',
          );
        }
      }
    }
  });

  test('三选一选项：含正确字母，不含屏幕上已错写的字母，三个互不相同', () {
    for (final w in ['mouth', 'small', 'pet', 'them', 'bird', 'apple']) {
      final it = spellSpotItemsFromJson({
        'words': [
          for (final x in [w, 'cat', 'dog', 'sun', 'sea']) {'en': x},
        ],
      })!.firstWhere((e) => e.word == w);
      expect(it.options.length, 3);
      expect(it.options.toSet().length, 3, reason: w);
      expect(it.options, contains(it.word[it.wrongIndex]));
      expect(it.options, isNot(contains(it.shown[it.wrongIndex])));
    }
  });

  testWidgets('找到错字母后要选对字母才能下一题；选错提示并不算一次答对', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: SpellSpotPage(assetPath: 'assets/data/pep/unit1.json', seed: 3),
      ),
    );
    final l0 = find.byKey(const ValueKey('spell-spot-letter-0'));
    for (var i = 0; i < 40 && l0.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    // 先点错字母直到出现三选一。
    for (var i = 0; i < 12; i++) {
      if (find
              .byKey(const ValueKey('spell-spot-notice'))
              .evaluate()
              .isNotEmpty &&
          find.textContaining('找到了').evaluate().isNotEmpty) {
        break;
      }
      final letter = find.byKey(ValueKey('spell-spot-letter-$i'));
      if (letter.evaluate().isEmpty) break;
      await tester.tap(letter, warnIfMissed: false);
      await tester.pump();
      if (find.textContaining('找到了').evaluate().isNotEmpty) break;
    }
    expect(find.byKey(const ValueKey('spell-spot-prompt')), findsOneWidget);
    expect(find.textContaining('找到了'), findsOneWidget);
    final opts = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey &&
          '${(w.key as ValueKey).value}'.startsWith('spell-spot-opt-'),
    );
    expect(opts, findsNWidgets(3));
    expect(find.byKey(const ValueKey('spell-spot-next')), findsNothing);
    // 逐个点：选错出提示，选对后出「下一题」。
    for (var k = 0; k < 3; k++) {
      await tester.tap(opts.at(k), warnIfMissed: false);
      await tester.pump();
      if (find.byKey(const ValueKey('spell-spot-next')).evaluate().isNotEmpty) {
        break;
      }
      expect(find.byKey(const ValueKey('spell-spot-notice')), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('spell-spot-next')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
