import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/sentence_tap_round.dart';

void main() {
  SentenceTapRound round(String en) => SentenceTapRound(
    items: [SentenceTapItem(id: 'x', en: en, zh: '测试')],
    seed: 1,
  );

  int cardOf(SentenceTapRound r, String text) => List.generate(
    r.cards.length,
    (i) => i,
  ).firstWhere((i) => !r.used[i] && r.cards[i] == text);

  test('并列句先点后一个词也对：I like brown and purple. 通过', () {
    final r = round('I like purple and brown.');
    for (final t in ['I', 'like', 'brown.', 'and', 'purple']) {
      expect(r.tap(cardOf(r, t)), isTrue, reason: t);
    }
    expect(r.itemDone, isTrue);
    expect(r.built.join(' '), 'I like brown and purple.');
    expect(r.totalWrong, 0);
  });

  test('按原顺序点仍然对，点其他词仍算错', () {
    final r = round('I like purple and brown.');
    expect(r.tap(cardOf(r, 'and')), isFalse);
    for (final t in ['I', 'like', 'purple', 'and', 'brown.']) {
      expect(r.tap(cardOf(r, t)), isTrue, reason: t);
    }
    expect(r.built.join(' '), 'I like purple and brown.');
    expect(r.totalWrong, 1);
  });

  test('先点 B 后，下一张必须是 and，再是 A（提示也按换序后的顺序）', () {
    final r2 = round('It\'s red and pink.');
    r2.tap(cardOf(r2, 'It\'s'));
    expect(r2.tap(cardOf(r2, 'pink.')), isTrue);
    expect(r2.cards[r2.nextCard!], 'and');
    r2.tap(cardOf(r2, 'and'));
    expect(r2.cards[r2.nextCard!], 'red');
  });
}
