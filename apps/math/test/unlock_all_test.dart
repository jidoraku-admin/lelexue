import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unlock/island_unlock.dart';
import 'package:lelexue_math/unlock/tool_unlock.dart';

// S-45-z 真人反馈（2026-12-14）：测试阶段先不上锁。
void main() {
  test('全部解锁：等级 1 时所有单元与工具都开放', () {
    const islands = IslandUnlockTable(null, true);
    for (var u = 1; u <= 7; u++) {
      expect(islands.isUnlocked(u, 1), isTrue);
    }
    const tools = ToolUnlockTable(null, true);
    expect(tools.statusAt(1).every((s) => s.unlocked), isTrue);
  });

  test('默认：第二单元等级 1 时仍锁定', () {
    const islands = IslandUnlockTable();
    expect(islands.isUnlocked(2, 1), isFalse);
  });
}
