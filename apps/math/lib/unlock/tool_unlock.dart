// 工具解锁（MA-33，#3；依据 docs/product/math-tools-unlock-design.md）。
// 工具列表与门槛由单元清单驱动：开放等级 = 所属单元的 unlockLevel，代码不写死。
// 等级只增不减；使用工具不影响掌握度与经验（不在此处理）。

import '../units/unit_manifest.dart';
import 'island_unlock.dart' show mathUnlockAll;

class ToolStatus {
  const ToolStatus({
    required this.tool,
    required this.unitNo,
    required this.requiredLevel,
    required this.unlocked,
  });

  final ToolSpec tool;
  final int unitNo;
  final int requiredLevel;
  final bool unlocked;

  /// 锁定态提示；已开放时为 null。
  String? get lockedHint => unlocked ? null : '升到 $requiredLevel 级开放';
}

class ToolUnlockTable {
  const ToolUnlockTable([this._override, this.unlockAll = mathUnlockAll]);

  /// 全部工具直接开放（测试环境，见 [mathUnlockAll]）。
  final bool unlockAll;

  /// 可选覆盖：工具编号 → 所需等级（后台解锁表接入用）。
  final Map<String, int>? _override;

  List<UnitSpec> get _units => [
        for (final u in mathUnitManifest)
          if (u.tool != null) u,
      ]..sort((a, b) => a.unitNo.compareTo(b.unitNo));

  int _levelOf(UnitSpec u) => _override?[u.tool!.id] ?? u.unlockLevel;

  /// 全部工具在 [level] 等级时的状态。
  List<ToolStatus> statusAt(int level) => [
        for (final u in _units)
          ToolStatus(
            tool: u.tool!,
            unitNo: u.unitNo,
            requiredLevel: _levelOf(u),
            unlocked: unlockAll || level >= _levelOf(u),
          ),
      ];

  /// 某单元的工具状态；该单元无工具或不存在时返回 null。
  ToolStatus? statusFor(int unitNo, int level) {
    for (final s in statusAt(level)) {
      if (s.unitNo == unitNo) return s;
    }
    return null;
  }

  /// 等级由 [from] 升到 [to] 时新开放的工具（用于一次性提示）。
  List<ToolSpec> newlyUnlocked(int from, int to) {
    if (to <= from) return const [];
    final before = <String>{
      for (final s in statusAt(from))
        if (s.unlocked) s.tool.id,
    };
    return [
      for (final s in statusAt(to))
        if (s.unlocked && !before.contains(s.tool.id)) s.tool,
    ];
  }

  static String newToolMessage(ToolSpec t) => '新工具已开放：${t.name}';
}
