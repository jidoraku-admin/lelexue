import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unlock/island_unlock.dart';

void main() {
  const table = IslandUnlockTable();

  test('第 1 岛始终开放', () {
    expect(table.isUnlocked(1, 1), isTrue);
  });

  test('第 2 岛在等级 1 时锁定，等级 2 时开放（占位门槛）', () {
    expect(table.levelFor(2), 2);
    expect(table.isUnlocked(2, 1), isFalse);
    expect(table.isUnlocked(2, 2), isTrue);
    expect(table.isUnlocked(2, 5), isTrue);
  });

  test('未配置的岛视为无门槛', () {
    expect(table.levelFor(99), 1);
    expect(table.isUnlocked(99, 1), isTrue);
  });

  test('unlockedAt 返回该等级下已开放的岛', () {
    expect(table.unlockedAt(1), {1});
    expect(table.unlockedAt(2), {1, 2});
  });

  test('门槛可由配置替换', () {
    const custom = IslandUnlockTable({2: 4});
    expect(custom.isUnlocked(2, 3), isFalse);
    expect(custom.isUnlocked(2, 4), isTrue);
  });
}
