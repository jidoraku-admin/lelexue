import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/sort_box_round.dart';

List<SortItem> _items() => [
  for (var i = 0; i < 6; i++)
    SortItem(id: 'f$i', label: 'f$i', category: 'food', audioId: 'a$i'),
  for (var i = 0; i < 3; i++)
    SortItem(id: 's$i', label: 's$i', category: 'stationery'),
];

void main() {
  test('盒子角标显示已收/总数', () {
    final r = SortBoxRound(items: _items());
    expect(r.categories.toSet(), {'food', 'stationery'});
    expect(r.boxLabel('food'), '0/6');
    expect(r.boxLabel('stationery'), '0/3');
  });

  test('点对目标收进盒子，点错弹回不扣分', () {
    final r = SortBoxRound(items: _items(), seed: 2);
    final wrong = r.pickable.firstWhere((i) => i != r.target, orElse: () => -1);
    expect(wrong, isNot(-1));
    expect(r.tap(wrong), SortMove.bounced);
    expect(r.bounces, 1);
    expect(r.done, isEmpty);
    final t = r.target!;
    final cat = r.items[t].category;
    expect(r.tap(t), SortMove.stored);
    expect(r.boxLabel(cat).startsWith('1/'), isTrue);
  });

  test('被压住的物品点不了', () {
    final r = SortBoxRound(items: _items(), seed: 5);
    final covered = [for (final p in r.piles) ...p.take(p.length - 1)];
    expect(covered, isNotEmpty);
    expect(r.tap(covered.first), SortMove.covered);
  });

  test('一直按提示能全部收完，盒子全满', () {
    final r = SortBoxRound(items: _items(), seed: 7);
    var guard = 0;
    while (!r.isFinished && guard++ < 100) {
      r.tap(r.hint!);
    }
    expect(r.isFinished, isTrue);
    expect(r.learned.length, 9);
    expect(r.boxFull('food') && r.boxFull('stationery'), isTrue);
    expect(r.target, isNull);
    expect(r.tap(0), SortMove.ignored);
  });

  test('id 重复报错', () {
    expect(
      () => SortBoxRound(items: [..._items(), _items().first]),
      throwsArgumentError,
    );
  });
}
