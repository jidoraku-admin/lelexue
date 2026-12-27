import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/read_along_score_round.dart';
import 'package:lelexue_english/ui/read_along_score_page.dart';
import 'package:material_ui/material_ui.dart';

// EN-T-640：整句跟读没有设备识别时，不再点「我读好了」就过，改成听后复述→选刚才听到的句子；
// 选错不扣分，同一句错两次先记住往下；整句跟读已有的 U1、U2 都能玩到结算。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  test('选错记一次：这一句不再算一次就会，但仍能往下', () {
    const a = ReadAlongScoreItem(id: 'a', en: 'Hello!', zh: '你好！');
    const b = ReadAlongScoreItem(id: 'b', en: 'Bye!', zh: '再见！');
    final r = ReadAlongScoreRound([a, b]);
    r.noteMiss();
    r.confirmSelf();
    expect(r.firstTryCorrect, 0);
    r.confirmSelf();
    expect(r.firstTryCorrect, 1);
    expect(r.finished, isTrue);
  });

  for (var n = 1; n <= 2; n++) {
    testWidgets('unit$n：没有设备识别也要选句子，整局玩到结算', (t) async {
      t.view.physicalSize = const Size(390, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: ReadAlongScorePage(assetPath: 'assets/data/pep/unit$n.json'),
        ),
      );
      final done = find.byKey(const ValueKey('read-along-score-result'));
      var sawPick = false;
      for (var i = 0; i < 120 && done.evaluate().isEmpty; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 80)),
        );
        await t.pump(const Duration(milliseconds: 100));
        final self = find.byKey(const Key('ras-self'));
        final opt = find.byWidgetPredicate(
          (w) =>
              w.key is ValueKey &&
              '${(w.key as ValueKey).value}'.startsWith('ras-opt-'),
        );
        if (self.evaluate().isNotEmpty) {
          await t.tap(self);
        } else if (opt.evaluate().isNotEmpty) {
          sawPick = true;
          await t.tap(opt.first);
        }
      }
      expect(sawPick, isTrue);
      expect(done, findsOneWidget);
    });
  }
}
