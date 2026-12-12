import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/game_item.dart';
import 'package:lelexue_english/domain/kit_uno_round.dart';
import 'package:lelexue_english/domain/word_uno.dart';

List<GameItem> _items() => [
  for (final w in ['hello', 'hi', 'bye', 'cat', 'dog', 'pig'])
    GameItem(id: w, text: w, label: '释义$w', detail: w),
];

void main() {
  test('canPlay 与英语层 WordUno 的规则一致', () {
    for (var seed = 0; seed < 8; seed++) {
      final kitRound = KitUnoRound.fromItems(_items(), pairs: 4, seed: seed);
      final plain = WordUno.fromItems(_items(), pairs: 4, seed: seed);
      for (var i = 0; i < plain.hand.length; i++) {
        expect(
          kitRound.canPlay(kitRound.hand[i]),
          plain.canPlay(plain.hand[i]),
        );
      }
    }
  });

  test('能出的牌经 kit 出牌并计分，出不了的不动手牌', () {
    final r = KitUnoRound.fromItems(_items(), pairs: 4, seed: 1);
    final n = r.hand.length;
    final bad = r.hand.where((c) => !r.canPlay(c)).toList();
    final good = r.hand.firstWhere((c) => !c.isWild && r.canPlay(c));
    for (final c in bad) {
      expect(r.play(c, chosenColor: 0), isFalse);
    }
    expect(r.hand.length, n);
    expect(r.play(good), isTrue);
    expect(r.hand.length, n - 1);
    expect(r.top, good);
    expect(r.scorer.correctIds.length, 1);
    expect(r.scorer.wrongIds.length, bad.where((c) => !c.isWild).length);
  });

  test('万能牌换色后按新颜色匹配', () {
    final r = KitUnoRound.fromItems(_items(), pairs: 4, seed: 4);
    r.hand.add(UnoCard.wild);
    expect(r.play(UnoCard.wild), isFalse);
    expect(r.play(UnoCard.wild, chosenColor: 2), isTrue);
    expect(r.top.color, 2);
    for (final c in r.hand) {
      expect(r.canPlay(c), c.isWild || c.color == 2);
    }
  });
}
