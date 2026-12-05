import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/chest.dart';

void main() {
  const pool = [
    ChestEntry(decorationId: 'hat', weight: 70),
    ChestEntry(decorationId: 'flag', weight: 25),
    ChestEntry(decorationId: 'crown', weight: 5),
  ];
  final none = <String>{};

  test('公开概率与权重一致且和为 1', () {
    final odds = publicOdds(pool);
    expect(odds.map((o) => o.decorationId), ['hat', 'flag', 'crown']);
    expect(odds[0].probability, closeTo(0.70, 1e-9));
    expect(odds[2].probability, closeTo(0.05, 1e-9));
    expect(odds.fold(0.0, (s, o) => s + o.probability), closeTo(1, 1e-9));
  });

  test('roll 按权重区间落到对应装饰（边界）', () {
    String id(int r) =>
        openChest(pool: pool, owned: none, roll: r)!.decorationId;
    expect(id(0), 'hat');
    expect(id(69), 'hat');
    expect(id(70), 'flag');
    expect(id(94), 'flag');
    expect(id(95), 'crown');
    expect(id(99), 'crown');
  });

  test('已拥有只标记非新，不改变结果（无保底）', () {
    final r = openChest(pool: pool, owned: {'hat'}, roll: 3)!;
    expect(r.decorationId, 'hat');
    expect(r.isNew, isFalse);
    expect(openChest(pool: pool, owned: none, roll: 3)!.isNew, isTrue);
  });

  test('roll 越界抛出，空池返回 null', () {
    expect(
      () => openChest(pool: pool, owned: none, roll: 100),
      throwsRangeError,
    );
    expect(
      () => openChest(pool: pool, owned: none, roll: -1),
      throwsRangeError,
    );
    expect(openChest(pool: const [], owned: none, roll: 0), isNull);
    expect(publicOdds(const []), isEmpty);
  });

  test('同一单元只给一次宝箱', () {
    expect(chestGranted(unit: 'U1', alreadyOpened: none), isTrue);
    expect(chestGranted(unit: 'U1', alreadyOpened: {'U1'}), isFalse);
  });
}
