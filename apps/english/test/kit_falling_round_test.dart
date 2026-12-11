import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/english_game_adapter.dart'
    show pointsForStreak;
import 'package:lelexue_english/domain/game_item.dart';
import 'package:lelexue_english/domain/kit_falling_round.dart';

List<GameItem> _items(int n) => [
  for (var i = 0; i < n; i++)
    GameItem(id: 'w$i', text: 'word$i', label: '词$i', detail: '词$i'),
];

KitFallingRound _round({int n = 8, int goal = 3, int lives = 3}) =>
    KitFallingRound(
      items: _items(n),
      goal: goal,
      scoreForStreak: pointsForStreak,
      lives: lives,
      seed: 5,
    );

void main() {
  test('依次接住全部目标即通关，连击加分', () {
    final r = _round();
    var points = 0;
    for (var s = 1; s <= 3; s++) {
      expect(r.isOver, isFalse);
      expect(r.hit(r.target), isTrue);
      points += pointsForStreak(s);
    }
    expect(r.isWon, isTrue);
    expect(r.score, 3);
    expect(r.points, points);
    expect(r.bestStreak, 3);
  });

  test('点干扰词扣命并清零连击，命用完即失败', () {
    final r = _round(lives: 2);
    r.hit(r.target);
    expect(r.hit(r.randomDistractor()), isFalse);
    expect(r.lives, 1);
    expect(r.streak, 0);
    r.hit(r.randomDistractor());
    expect(r.isOver, isTrue);
    expect(r.isWon, isFalse);
  });

  test('目标飞走扣命，目标排到队尾仍须接住', () {
    final r = _round(goal: 2);
    final first = r.target;
    r.targetEscaped();
    expect(r.lives, 2);
    expect(r.target.id, isNot(first.id));
    r.hit(r.target);
    expect(r.target.id, first.id);
    r.hit(r.target);
    expect(r.isWon, isTrue);
  });

  test('词太少时缩小目标数并保留干扰词', () {
    final r = _round(n: 3, goal: 10);
    expect(r.goal, 2);
    expect(r.randomDistractor().id, isNot(r.target.id));
  });
}
