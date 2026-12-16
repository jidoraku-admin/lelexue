// MA-33：工具解锁（清单驱动）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:lelexue_math/unlock/tool_unlock.dart';

void main() {
  const table = ToolUnlockTable();

  test('第 1 单元无工具；第 2–7 单元各一件，门槛取自清单', () {
    expect(unitSpecFor(1)!.tool, isNull);
    final all = table.statusAt(1);
    expect(all.map((s) => s.unitNo), [2, 3, 4, 5, 6, 7]);
    for (final s in all) {
      expect(s.requiredLevel, unitSpecFor(s.unitNo)!.unlockLevel);
    }
    expect(all.map((s) => s.tool.name), [
      '算序笔',
      '刻度尺',
      '竖式格',
      '角卡',
      '分块条',
      '回看册',
    ]);
    expect(all.map((s) => s.tool.id).toSet().length, 6);
  });

  test('锁定态提示与按等级开放，只增不减', () {
    expect(table.statusFor(2, 1)!.unlocked, isFalse);
    expect(table.statusFor(2, 1)!.lockedHint, '升到 2 级开放');
    expect(table.statusFor(2, 2)!.unlocked, isTrue);
    expect(table.statusFor(2, 2)!.lockedHint, isNull);
    expect(table.statusFor(1, 5), isNull);
    var prev = 0;
    for (var l = 1; l <= 60; l++) {
      final n = table.statusAt(l).where((s) => s.unlocked).length;
      expect(n >= prev, isTrue);
      prev = n;
    }
    expect(prev, 6);
  });

  test('升级时只提示新开放的工具', () {
    expect(table.newlyUnlocked(1, 2).map((t) => t.name), ['算序笔']);
    expect(table.newlyUnlocked(2, 2), isEmpty);
    expect(table.newlyUnlocked(3, 2), isEmpty);
    expect(table.newlyUnlocked(1, 9).length, 2);
    expect(ToolUnlockTable.newToolMessage(unitSpecFor(3)!.tool!), '新工具已开放：刻度尺');
  });

  test('后台覆盖门槛', () {
    const t = ToolUnlockTable({'tool-u02-order': 5});
    expect(t.statusFor(2, 2)!.unlocked, isFalse);
    expect(t.statusFor(2, 5)!.unlocked, isTrue);
  });
}
