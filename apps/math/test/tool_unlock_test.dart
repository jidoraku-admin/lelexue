// MA-33：工具解锁（清单驱动）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:lelexue_math/unlock/tool_unlock.dart';

void main() {
  test('第 1 单元无工具，第 2–7 单元各一件，编号与设计稿一致', () {
    expect(unitSpecFor(1)!.tool, isNull);
    final ids = [for (final u in mathUnitManifest) u.tool?.id];
    expect(ids, [
      null,
      'tool-u02-order',
      'tool-u03-ruler',
      'tool-u04-grid',
      'tool-u05-corner',
      'tool-u06-fraction',
      'tool-u07-review',
    ]);
  });

  test('门槛随开岛等级，只增不减', () {
    var prev = 0;
    for (var l = 1; l <= 8; l++) {
      final n = toolStatusesAt(l).where((s) => s.isUnlocked).length;
      expect(n, greaterThanOrEqualTo(prev));
      prev = n;
    }
    expect(toolStatusesAt(1).any((s) => s.isUnlocked), isFalse);
    expect(toolStatusesAt(7).every((s) => s.isUnlocked), isTrue);
    expect(toolStatusesAt(3).where((s) => s.isUnlocked).length, 2);
  });

  test('锁定提示与新开放提示', () {
    final s = toolStatusesAt(1).first;
    expect(s.lockedHint, '升到 2 级开放');
    final n = newlyUnlockedTools(1, 2);
    expect(n.map((t) => t.id), ['tool-u02-order']);
    expect(toolUnlockedMessage(n.single), '新工具已开放：算序笔');
    expect(newlyUnlockedTools(2, 2), isEmpty);
    expect(newlyUnlockedTools(1, 4).length, 3);
  });

  test('工具只在所属单元、达到等级后可用', () {
    expect(toolUsable(1, 7), isFalse);
    expect(toolUsable(2, 1), isFalse);
    expect(toolUsable(2, 2), isTrue);
    expect(toolUsable(99, 7), isFalse);
  });

  test('改清单即改门槛（不写死）', () {
    const m = [
      UnitSpec(
        unitNo: 2,
        title: 't',
        dataFile: null,
        allowedGames: {},
        guideOpening: '',
        entryText: '',
        unlockLevel: 5,
        tool: ToolSpec(id: 'x', name: 'X', hint: ''),
      ),
    ];
    expect(toolStatusesAt(4, m).single.isUnlocked, isFalse);
    expect(toolStatusesAt(5, m).single.isUnlocked, isTrue);
  });
}
