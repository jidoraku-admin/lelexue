// MA-40-b：岛按顺序逐个开放——只靠第 1 单元（及更早岛）的经验上限，不能越过下一座岛。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unlock/island_unlock.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:lelexue_math/xp/xp_ledger.dart';

int _kps(int unitNo) => int.parse(
  RegExp(r'（(\d+) 个知识点').firstMatch(unitSpecFor(unitNo)!.entryText)!.group(1)!,
);

void main() {
  const perKp = 10 + 15 + 10; // 1★ + 2★ + 3★ 经验上限
  final xpPerLevel = const XpConfig().xpPerLevel;
  int levelAtXp(int xp) => 1 + xp ~/ xpPerLevel;

  test('第 N 岛（N≥3）不能只靠第 1..N-2 单元的经验上限开放，但第 1..N-1 单元可达', () {
    const table = IslandUnlockTable();
    var older = 0; // 单元 1..N-2 的经验上限
    var prev = 0; // 单元 1..N-1 的经验上限
    for (var n = 1; n <= 7; n++) {
      if (n >= 3) {
        expect(
          table.isUnlocked(n, levelAtXp(older)),
          isFalse,
          reason: '第 $n 岛不应提前开放',
        );
        expect(
          table.isUnlocked(n, levelAtXp(prev)),
          isTrue,
          reason: '第 $n 岛应可达',
        );
      }
      older = prev;
      prev += _kps(n) * perKp;
    }
  });

  test('第 1 单元经验封顶时，只第 2 岛开放', () {
    final level = levelAtXp(_kps(1) * perKp);
    expect(const IslandUnlockTable().unlockedAt(level), <int>{1, 2});
  });

  test('开放等级逐岛严格递增', () {
    const t = IslandUnlockTable();
    for (var n = 2; n <= 7; n++) {
      expect(t.levelFor(n), greaterThan(t.levelFor(n - 1)));
    }
  });
}
