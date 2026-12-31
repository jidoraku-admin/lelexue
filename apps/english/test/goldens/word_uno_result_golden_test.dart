import 'dart:math';

import 'package:lelexue_english/data/speech_player.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/word_uno_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-400：单词 UNO 结算页 golden（决定 0094）；原 EN-T-325：玩到结算——390、1280 宽，依次点手牌（万能牌选色）、
/// 无牌可出就摸牌，直到出完手牌出现「再来一局」。
/// 每个文件只放一个用例：同文件内多个用例共用 rootBundle 缓存，资源会偶发读不到。
void main() {
  SpeechPlayer.enabled = false;
  final rng = Random(7);
  testWidgets('单词 UNO：玩到结算页并截图', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    for (final width in [390.0]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(width),
          home: const WordUnoPage(assetPath: 'assets/data/pep/unit1.json'),
        ),
      );
      final hand = find.descendant(
        of: find.byType(SingleChildScrollView),
        matching: find.byType(InkWell),
      );
      for (var i = 0; i < 40 && hand.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(hand, findsWidgets, reason: '$width 整屏空白：没有手牌');

      final done = find.textContaining('一组');
      for (var n = 0; n < 1500 && done.evaluate().isEmpty; n++) {
        final count = hand.evaluate().length;
        var played = false;
        final order = List<int>.generate(count, (i) => i)..shuffle(rng);
        for (final k in order) {
          if (played) break;
          final before = hand.evaluate().length;
          await tester.ensureVisible(hand.at(k));
          await tester.tap(hand.at(k), warnIfMissed: false);
          await tester.pump(const Duration(milliseconds: 50));
          final color = find.text(['红', '蓝', '绿', '橙'][rng.nextInt(4)]);
          if (color.evaluate().isNotEmpty) {
            await tester.tap(color);
            await tester.pump(const Duration(milliseconds: 50));
          }
          played =
              done.evaluate().isNotEmpty || hand.evaluate().length < before;
        }
        if (!played) {
          final draw = find.textContaining('摸牌');
          final stuck = find.text('卡住了，重新发牌');
          if (stuck.evaluate().isNotEmpty) {
            await tester.tap(stuck);
          } else if (draw.evaluate().isNotEmpty) {
            await tester.tap(draw);
          }
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(tester.takeException(), isNull, reason: '$width');
      }
      expect(done, findsOneWidget, reason: '$width 没有到结算');
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/word_uno_result.png'),
      );
    }
  });
}
