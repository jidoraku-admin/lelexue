// 工具解锁（MA-33，依据 docs/product/math-tools-unlock-design.md，MA-24 定稿）。
// 清单驱动：工具与开放等级都来自 [mathUnitManifest]，代码不写死。
// 解锁只增不减；使用工具不影响掌握度、经验与作答次数。

import '../units/unit_manifest.dart';

class ToolEntry {
  const ToolEntry({required this.unitNo, required this.tool, required this.level});

  final int unitNo;
  final UnitTool tool;

  /// 开放等级（等于所属岛的开岛等级）。
  final int level;
}

class ToolUnlockTable {
  const ToolUnlockTable([this._manifest = mathUnitManifest]);

  final List<UnitSpec> _manifest;

  /// 全部工具，按清单顺序；第 1 单元无工具。
  List<ToolEntry> get tools => [
        for (final u in _manifest)
          if (u.tool != null)
            ToolEntry(unitNo: u.unitNo, tool: u.tool!, level: u.unlockLevel),
      ];

  ToolEntry? toolForUnit(int unitNo) {
    for (final t in tools) {
      if (t.unitNo == unitNo) return t;
    }
    return null;
  }

  bool isUnlocked(String toolId, int level) {
    for (final t in tools) {
      if (t.tool.id == toolId) return level >= t.level;
    }
    return false;
  }

  /// 在 [level] 等级已开放的工具编号。
  Set<String> unlockedAt(int level) =>
      {for (final t in tools) if (level >= t.level) t.tool.id};

  /// 等级由 [from] 升到 [to] 时新开放的工具（只增不减；to<=from 为空）。
  List<ToolEntry> newlyUnlocked(int from, int to) =>
      [for (final t in tools) if (t.level > from && t.level <= to) t];

  /// 一次性提示文案。
  String openedText(ToolEntry t) => '新工具已开放：${t.tool.name}';

  /// 锁定态文案。
  String lockedText(ToolEntry t) => '升到 ${t.level} 级开放';
}
