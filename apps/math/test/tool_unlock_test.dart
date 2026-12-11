// MA-33：工具解锁，清单驱动。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:lelexue_math/unlock/island_unlock.dart';
import 'package:lelexue_math/unlock/tool_unlock.dart';

void main() {
  const table = ToolUnlockTable();

  test('第 1 单元无工具，第 2–7 单元各一件，门槛等于开岛等级', () {
    expect(unitSpecFor(1)!.tool, isNull);
    expect(table.toolForUnit(1), isNull);
    expect(table.tools.map((t) => t.tool.name),
        ['算序笔', '刻度尺', '竖式格', '角卡', '分块条', '回看册']);
    for (final t in table.tools) {
      expect(t.level, const IslandUnlockTable().levelFor(t.unitNo));
    }
    expect(table.tools.map((t) => t.tool.id).toSet().length, 6);
  });

  test('按等级解锁，只增不减', () {
    expect(table.unlockedAt(1), isEmpty);
    expect(table.isUnlocked('tool-u02-order', 1), isFalse);
    expect(table.isUnlocked('tool-u02-order', 2), isTrue);
    expect(table.unlockedAt(7).length, 6);
    for (var l = 1; l < 7; l++) {
      expect(table.unlockedAt(l + 1).containsAll(table.unlockedAt(l)), isTrue);
    }
    expect(table.isUnlocked('nope', 9), isFalse);
  });

  test('升级提示与锁定文案', () {
    final n = table.newlyUnlocked(1, 3);
    expect(n.map((t) => t.tool.name), ['算序笔', '刻度尺']);
    expect(table.newlyUnlocked(3, 3), isEmpty);
    expect(table.newlyUnlocked(5, 2), isEmpty);
    expect(table.openedText(n.first), '新工具已开放：算序笔');
    expect(table.lockedText(n.last), '升到 3 级开放');
  });

  test('作用说明不含答案提示', () {
    for (final t in table.tools) {
      expect(t.tool.purpose.contains('答案'), isFalse);
    }
  });
}
