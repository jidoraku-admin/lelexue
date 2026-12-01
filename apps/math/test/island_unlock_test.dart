import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unlock/island_unlock.dart';

void main() {
  const table = IslandUnlockTable();

  test('占位解锁表：第 1 岛 1 级开放，第 2 岛 2 级开放', () {
    expect(table.requiredLevelOf(1), 1);
    expect(table.requiredLevelOf(2), 2);
    expect(table.isOpen(1, 1), isTrue);
    expect(table.isOpen(2, 1), isFalse);
    expect(table.isOpen(2, 2), isTrue);
  });

  test('不在表中的岛屿不开放', () {
    expect(table.requiredLevelOf(9), isNull);
    expect(table.isOpen(9, 99), isFalse);
  });

  test('openedIslands 按等级返回已开放岛屿', () {
    expect(table.openedIslands(1), [1]);
    expect(table.openedIslands(2), [1, 2]);
    expect(table.openedIslands(5), [1, 2]);
  });

  test('newlyOpened 只返回尚未提示过的岛屿', () {
    expect(table.newlyOpened({1}, 1), isEmpty);
    expect(table.newlyOpened({1}, 2), [2]);
    expect(table.newlyOpened({1, 2}, 3), isEmpty);
  });

  test('解锁不回退：等级只看当前值，已开放的岛在更高等级仍开放', () {
    expect(table.isOpen(2, 3), isTrue);
  });

  test('岛屿名称与教材单元一致（第 2 单元 混合运算）', () {
    final island2 = mathIslands.firstWhere((i) => i.id == 2);
    expect(island2.unit, 2);
    expect(island2.name, '混合运算');
  });
}
