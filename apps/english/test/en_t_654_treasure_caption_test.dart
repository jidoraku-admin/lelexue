import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/treasure_match_page.dart';
import 'package:material_ui/material_ui.dart';

// EN-T-654：寻宝配对——家人（U2）和数字（U6）的图只靠图分不清，每张图下加中文小标；其他单元不加。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());
  const base = 'assets/data/pep';

  for (final n in [2, 3, 6]) {
    testWidgets('unit$n：${n == 3 ? '不加' : '加'}中文小标', (t) async {
      t.view.physicalSize = const Size(390, 1000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final unitSrc = File('$base/unit$n.json').readAsStringSync();
      final zhs = [
        for (final w in (jsonDecode(unitSrc) as Map)['words'] as List)
          '${(w as Map)['zh']}',
      ];
      await t.pumpWidget(
        MaterialApp(
          home: TreasureMatchPage(
            assetPath: '$base/unit$n.json',
            dataSource: File('$base/treasure_match.json').readAsStringSync(),
            unitSource: unitSrc,
            seed: 1,
          ),
        ),
      );
      final tile = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey &&
            '${(w.key as ValueKey).value}'.startsWith('treasure-tile-'),
      );
      for (var i = 0; i < 40 && tile.evaluate().isEmpty; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(tile, findsNWidgets(9));
      final withZh = [
        for (var i = 0; i < 9; i++)
          find
              .descendant(of: tile.at(i), matching: find.byType(Text))
              .evaluate()
              .where((e) => zhs.contains((e.widget as Text).data))
              .isNotEmpty,
      ];
      expect(withZh.every((x) => x == (n != 3)), isTrue, reason: 'U$n $withZh');
    });
  }
}
