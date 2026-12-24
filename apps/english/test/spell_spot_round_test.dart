import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/spell_spot_round.dart';

List<SpellSpotItem> _items() => [
  SpellSpotItem(id: 'a', word: 'apple', shown: 'apble'),
  SpellSpotItem(id: 'b', word: 'bread', shown: 'bxead'),
  SpellSpotItem(id: 'c', word: 'milk', shown: 'milt'),
  SpellSpotItem(id: 'd', word: 'rice', shown: 'rica'),
  SpellSpotItem(id: 'e', word: 'egg', shown: 'ebg'),
  SpellSpotItem(id: 'f', word: 'cake', shown: 'cske'),
];

void main() {
  test('题目必须恰有一个字母不同', () {
    expect(
      () => SpellSpotItem(id: 'x', word: 'cat', shown: 'cat'),
      throwsArgumentError,
    );
    expect(
      () => SpellSpotItem(id: 'x', word: 'cat', shown: 'cats'),
      throwsArgumentError,
    );
    expect(
      () => SpellSpotItem(id: 'x', word: 'cat', shown: 'dot'),
      throwsArgumentError,
    );
  });

  test('点错只提示不前进，点对前进', () {
    final r = SpellSpotRound(items: _items(), seed: 1);
    expect(r.total, 5);
    final w = r.current!.wrongIndex;
    expect(r.tap((w + 1) % r.current!.shown.length), SpotMove.wrong);
    expect(r.misses, 1);
    expect(r.done, 0);
    expect(r.tap(w), SpotMove.right);
    expect(r.done, 1);
  });

  test('按提示做完结束，之后忽略', () {
    final r = SpellSpotRound(items: _items(), seed: 2);
    while (!r.isFinished) {
      r.tap(r.hint!);
    }
    expect(r.learned.length, 5);
    expect(r.tap(0), SpotMove.ignored);
    expect(() => SpellSpotRound(items: []), throwsArgumentError);
  });
}
