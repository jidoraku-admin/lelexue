import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/picture_guess_round.dart';
import 'package:lelexue_english/ui/guess_game_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-618：20 个问题六个单元 × 390/1280 宽都能玩到结算（先问、再点图猜），不卡住、不空白。
void main() {
  final data = jsonDecode(
    File('assets/data/pep/guess_clues.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('每单元 6–8 张卡，每个问题都能分开卡片，卡片都有配图', () {
    for (var u = 1; u <= 6; u++) {
      final c = guessCluesFromJson(data, 'unit$u');
      expect(c.cards.length, inInclusiveRange(6, 8), reason: 'U$u');
      expect(c.questions.length, greaterThanOrEqualTo(5), reason: 'U$u');
      for (final q in c.questions) {
        final yes = c.cards.where(q.yes.contains).length;
        expect(yes, inExclusiveRange(0, c.cards.length), reason: q.text);
      }
      for (final w in c.cards) {
        expect(File('assets/art/pep/words/$w.svg').existsSync(), isTrue);
      }
    }
  });

  testWidgets('六个单元都能玩到结算', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    for (final width in [390.0, 1280.0]) {
      tester.view.physicalSize = Size(width, 1000);
      for (var u = 1; u <= 6; u++) {
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey('$width-$u'),
            home: GuessGamePage(
              assetPath: 'assets/data/pep/unit$u.json',
              fixedSecretIndex: u,
            ),
          ),
        );
        final intro = find.byKey(const Key('guess-intro'));
        for (var i = 0; i < 40 && intro.evaluate().isEmpty; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 200)),
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(intro, findsOneWidget, reason: 'U$u $width 整屏空白');
        // 先问一个问题，再把卡片逐个点一遍：猜中或猜错两次都结算。
        await tester.tap(find.byKey(const Key('guess-q-0')));
        await tester.pump();
        final result = find.byKey(const ValueKey('guess-game-result'));
        for (final w in guessCluesFromJson(data, 'unit$u').cards) {
          if (result.evaluate().isNotEmpty) break;
          final f = find.byKey(Key('guess-card-$w'));
          await tester.ensureVisible(f);
          await tester.tap(f, warnIfMissed: false);
          await tester.pump(const Duration(milliseconds: 50));
          expect(tester.takeException(), isNull);
        }
        expect(result, findsOneWidget, reason: 'U$u $width 没有到结算');
        expect(find.textContaining('一组'), findsOneWidget);
        expect(find.text('这一局学到了什么'), findsOneWidget);
      }
    }
  });
}
