import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unlock/tool_unlock.dart';
import 'package:lelexue_math/units/unit_manifest.dart';

void main() {
  const table = ToolUnlockTable();

  test('第 1 单元无工具，第 2–7 单元各一件，门槛等于开岛等级', () {
    expect(table.toolForUnit(1), isNull);
    expect(table.tools.map((t) => t.unitNo), [2, 3, 4, 5, 6, 7]);
    for (final t in table.tools) {
      expect(t.requiredLevel, unitSpecFor(t.unitNo)!.unlockLevel);
    }
    expect(table.tools.map((t) => t.name),
        ['算序笔', '刻度尺', '竖式格', '角卡', '分块条', '回看册']);
  });

  test('按等级解锁且只增不减', () {
    expect(table.unlockedAt(1), isEmpty);
    expect(table.unlockedAt(3), {'tool-u02-order', 'tool-u03-ruler'});
    for (var l = 1; l < 8; l++) {
      expect(table.unlockedAt(l + 1).containsAll(table.unlockedAt(l)), isTrue);
    }
  });

  test('新开放提示与锁定提示', () {
    final n = table.newlyUnlocked(1, 2);
    expect(n.single.name, '算序笔');
    expect(table.unlockNotice(n.single), '新工具已开放：算序笔');
    expect(table.newlyUnlocked(2, 2), isEmpty);
    expect(table.newlyUnlocked(1, 4).length, 3);
    expect(table.lockedHint(table.toolForUnit(5)!), '升到 5 级开放');
  });

  test('工具只在所属单元内可用且须已开放', () {
    final t = table.toolForUnit(4)!;
    expect(table.usableIn(t, 4, 4), isTrue);
    expect(table.usableIn(t, 4, 3), isFalse);
    expect(table.usableIn(t, 3, 7), isFalse);
  });

  test('后台配置可覆盖门槛', () {
    const t2 = ToolUnlockTable({'tool-u02-order': 5});
    expect(t2.toolForUnit(2)!.requiredLevel, 5);
  });
}
