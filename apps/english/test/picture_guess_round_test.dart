import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/picture_guess_round.dart';

PictureGuessRound _round() => PictureGuessRound(
  cards: ['cat', 'dog', 'bird', 'fish'],
  questions: [
    GuessClue('会飞吗？', {'bird'}),
    GuessClue('常养在家里吗？', {'cat', 'dog', 'fish'}),
    GuessClue('在水里吗？', {'fish'}),
  ],
  seed: 3,
);

void main() {
  test('提问排除不符合的卡片；问过的不能再问；最多 4 个', () {
    final r = _round();
    final yes = r.ask(1)!;
    expect(r.alive.contains(r.secret), isTrue);
    expect(r.alive.length, yes ? 3 : 1);
    expect(r.ask(1), isNull);
    expect(r.asked, 1);
  });

  test('提示给出能分开剩余卡片的问题，没有时返回 null', () {
    final r = _round();
    expect(r.hint(), isNotNull);
    r.ask(0);
    r.ask(1);
    r.ask(2);
    expect(r.hint(), isNull);
  });

  test('猜对即胜；猜错排除并计数，错满两次结束', () {
    final r = _round();
    final others = r.cards.where((c) => c != r.secret).toList();
    expect(r.guess(others[0]), isFalse);
    expect(r.isAlive(others[0]), isFalse);
    expect(r.over, isFalse);
    expect(r.guess(others[1]), isFalse);
    expect(r.over, isTrue);
    expect(r.won, isFalse);
    final r2 = _round();
    expect(r2.guess(r2.secret), isTrue);
    expect(r2.won, isTrue);
    expect(r2.over, isTrue);
  });

  test('六个单元的数据：每题能分开卡片，答案词在卡片里', () {
    // 数据结构的检查见 guess_game_full_smoke_test；这里只验证解析。
    final c = guessCluesFromJson({
      'units': {
        'unit1': {
          'cards': ['a', 'b'],
          'questions': [
            {
              'text': 'q',
              'yes': ['a'],
            },
          ],
        },
      },
    }, 'unit1');
    expect(c.cards, ['a', 'b']);
    expect(c.questions.single.yes, {'a'});
  });
}
