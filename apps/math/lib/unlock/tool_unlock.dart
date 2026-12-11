// 工具解锁（MA-33，依据 docs/product/math-tools-unlock-design.md）。
// 门槛 = 所属岛开岛等级，全部取自单元清单；解锁只增不减。
import '../units/unit_manifest.dart';

enum ToolState { locked, unlocked }

class ToolStatus {
  const ToolStatus(this.unit, this.tool, this.state);
  final UnitSpec unit;
  final ToolSpec tool;
  final ToolState state;

  bool get isUnlocked => state == ToolState.unlocked;

  /// 锁定时的提示，如「升到 3 级开放」。
  String get lockedHint => '升到 ${unit.unlockLevel} 级开放';
}

/// 在 [level] 等级时各工具的状态（只含有工具的单元）。
List<ToolStatus> toolStatusesAt(int level, [List<UnitSpec>? manifest]) => [
      for (final u in manifest ?? mathUnitManifest)
        if (u.tool != null)
          ToolStatus(u, u.tool!,
              level >= u.unlockLevel ? ToolState.unlocked : ToolState.locked),
    ];

/// 等级从 [before] 升到 [after] 时新开放的工具。
List<ToolSpec> newlyUnlockedTools(int before, int after,
        [List<UnitSpec>? manifest]) =>
    [
      for (final u in manifest ?? mathUnitManifest)
        if (u.tool != null && before < u.unlockLevel && after >= u.unlockLevel)
          u.tool!,
    ];

/// 「新工具已开放：{名称}」提示文案。
String toolUnlockedMessage(ToolSpec t) => '新工具已开放：${t.name}';

/// 某单元的工具在 [level] 是否可用（工具只在所属单元可用）。
bool toolUsable(int unitNo, int level, [List<UnitSpec>? manifest]) {
  for (final u in manifest ?? mathUnitManifest) {
    if (u.unitNo == unitNo) return u.tool != null && level >= u.unlockLevel;
  }
  return false;
}
