import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/treasure_match_round.dart';
import 'package:lelexue_english/ui/treasure_match_page.dart';
import 'package:material_ui/material_ui.dart';

// EN-T-642：寻宝配对重做——六个单元、390/1280 宽整局（听音找图→看词找图）玩到结算，
// 每个词池都有 ≥9 个本单元词。点错盖上、错两次亮出正确的一张。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());
  const base = 'assets/data/pep';
  final json = jsonDecode(
    File('$base/treasure_match.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  for (var n = 1; n <= 6; n++) {
    test('unit$n：词池 ≥9，词都在本单元词表里', () {
      final u = jsonDecode(
        File('$base/unit$n.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final zh = {
        for (final w in u['words'] as List) '${(w as Map)['en']}': '${w['zh']}',
      };
      final pool = treasureWordsFromJson(json, zh, 'unit$n');
      expect(pool.length, greaterThanOrEqualTo(9));
      final raw = ((json['units'] as Map)['unit$n'] as Map)['words'] as List;
      expect(pool.length, raw.length, reason: '有词不在本单元词表里');
    });
  }

  for (final width in [390.0, 1280.0]) {
    for (var n = 1; n <= 6; n++) {
      testWidgets('unit$n ${width.toInt()} 宽：整局玩到结算', (t) async {
        t.view.physicalSize = Size(width, 1000);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final unitSrc = File('$base/unit$n.json').readAsStringSync();
        final zh = {
          for (final w in (jsonDecode(unitSrc) as Map)['words'] as List)
            '${(w as Map)['en']}': '${w['zh']}',
        };
        // 同一个池、同一个种子，在测试里摆一局一模一样的，用来知道每一步的目标是谁。
        final mirror = TreasureMatchRound(
          pool: treasureWordsFromJson(json, zh, 'unit$n'),
          seed: n,
        );
        await t.pumpWidget(
          MaterialApp(
            home: TreasureMatchPage(
              assetPath: '$base/unit$n.json',
              dataSource: File('$base/treasure_match.json').readAsStringSync(),
              unitSource: unitSrc,
              seed: n,
            ),
          ),
        );
        await t.pump(const Duration(milliseconds: 300));
        // 第一站是听音：题面不写出英文词。
        expect(find.text('听一听，点出你听到的那张图'), findsOneWidget);
        // 先点错一张：这张盖上。
        final wrong = mirror.phase.tiles.firstWhere((w) => w != mirror.target);
        await t.tap(find.byKey(Key('treasure-tile-${wrong.en}')));
        await t.pump(const Duration(milliseconds: 250));
        expect(find.byKey(const Key('treasure-note')), findsOneWidget);
        expect(find.byIcon(Icons.close), findsOneWidget);
        var sawRead = false;
        var guard = 0;
        while (!mirror.finished && guard++ < 30) {
          if (mirror.phase.mode == TreasureMode.read) {
            sawRead = true;
            // 看词站：目标英文词写在题面上。
            expect(
              t.widget<Text>(find.byKey(const Key('treasure-goal'))).data,
              mirror.target.en,
            );
          }
          final en = mirror.target.en;
          await t.tap(find.byKey(Key('treasure-tile-$en')));
          await t.pump(const Duration(milliseconds: 250));
          mirror.pick(en);
        }
        expect(sawRead, isTrue);
        await t.pump(const Duration(milliseconds: 300));
        expect(find.byKey(const Key('treasure-result')), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }
  }
}
