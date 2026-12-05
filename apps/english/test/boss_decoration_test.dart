import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/boss_decoration.dart';

void main() {
  const rewards = [
    BossReward(unit: 'U1', decorationIds: ['lamp1', 'tree1'], areaId: 'area2'),
    BossReward(unit: 'U2', decorationIds: ['house2']),
  ];

  test('未通过任何 Boss 不解锁', () {
    final u = unlocksForPassedBosses(rewards: rewards, passedUnits: {});
    expect(u.decorationIds, isEmpty);
    expect(u.areaIds, isEmpty);
  });

  test('通过 U1 解锁其固定装饰与区域，不含 U2', () {
    final u = unlocksForPassedBosses(rewards: rewards, passedUnits: {'U1'});
    expect(u.decorationIds, {'lamp1', 'tree1'});
    expect(u.areaIds, {'area2'});
  });

  test('同输入同输出（不随机）', () {
    final a = unlocksForPassedBosses(
      rewards: rewards,
      passedUnits: {'U1', 'U2'},
    );
    final b = unlocksForPassedBosses(
      rewards: rewards,
      passedUnits: {'U2', 'U1'},
    );
    expect(a.decorationIds, b.decorationIds);
    expect(a.decorationIds, {'lamp1', 'tree1', 'house2'});
  });

  test('重复通过不再提示新增', () {
    final first = newlyUnlockedByBoss(
      rewards: rewards,
      passedBefore: {},
      unit: 'U1',
    );
    expect(first.decorationIds, {'lamp1', 'tree1'});
    final again = newlyUnlockedByBoss(
      rewards: rewards,
      passedBefore: {'U1'},
      unit: 'U1',
    );
    expect(again.decorationIds, isEmpty);
    expect(again.areaIds, isEmpty);
  });
}
