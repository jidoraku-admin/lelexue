import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/fish_food_round.dart';

List<FoodItem> _items([int n = 8]) => [
  for (var i = 0; i < n; i++) FoodItem(id: 'f$i', label: 'food$i'),
];

void main() {
  test('出题不少于 4 题且不重复', () {
    final r = FishFoodRound(items: _items(), seed: 1);
    expect(r.total, 5);
    expect(r.queue.toSet().length, r.total);
  });

  test('捞错放回不扣分，捞对前进', () {
    final r = FishFoodRound(items: _items(), seed: 2);
    final wrong = [
      for (var i = 0; i < r.pot.length; i++) i,
    ].firstWhere((i) => i != r.target);
    expect(r.fish(wrong), FishMove.released);
    expect(r.releases, 1);
    expect(r.caught, 0);
    expect(r.fish(r.target!), FishMove.caught);
    expect(r.caught, 1);
  });

  test('按提示捞完结束，之后忽略', () {
    final r = FishFoodRound(items: _items(), seed: 3);
    var guard = 0;
    while (!r.isFinished && guard++ < 50) {
      r.fish(r.hint!);
    }
    expect(r.isFinished, isTrue);
    expect(r.learned.length, 5);
    expect(r.target, isNull);
    expect(r.fish(0), FishMove.ignored);
  });

  test('食材少于题数时按食材数出题；参数错误报错', () {
    expect(FishFoodRound(items: _items(3), questions: 5).total, 3);
    expect(() => FishFoodRound(items: _items(1)), throwsArgumentError);
    expect(
      () => FishFoodRound(items: [..._items(2), _items(2).first]),
      throwsArgumentError,
    );
  });
}
