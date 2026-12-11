// 工具解锁（MA-33，#3；依据 docs/product/math-tools-unlock-design.md，MA-RV-63 定稿）。
//
// 工具清单与门槛都来自单元清单（unit_manifest.dart），代码不写死；
// 工具开放等级 = 所属岛的开岛等级。解锁只增不减；使用工具不改变掌握度与经验。
import '../units/unit_manifest.dart';

/// 一件工具及其所属单元、开放等级。
class MathTool {
  const MathTool({
    required this.id,
    required this.name,
    required this.summary,
    required this.unitNo,
    required this.requiredLevel,
  });

  final String id;
  final String name;
  final String summary;
  final int unitNo;
  final int requiredLevel;
}

class ToolUnlockTable {
  /// [override]：工具编号 → 所需等级（后台配置接管用）；缺省取单元清单。
  const ToolUnlockTable([this._override]);

  final Map<String, int>? _override;

  /// 按单元号顺序的全部工具。
  List<MathTool> get tools => [
        for (final u in mathUnitManifest)
          if (u.tool != null)
            MathTool(
              id: u.tool!.id,
              name: u.tool!.name,
              summary: u.tool!.summary,
              unitNo: u.unitNo,
              requiredLevel: _override?[u.tool!.id] ?? u.unlockLevel,
            ),
      ];

  /// 某单元的工具；该单元无工具（如第 1 单元）时为 null。
  MathTool? toolForUnit(int unitNo) {
    for (final t in tools) {
      if (t.unitNo == unitNo) return t;
    }
    return null;
  }

  /// 在 [level] 等级时该工具是否已开放。
  bool isUnlocked(MathTool tool, int level) => level >= tool.requiredLevel;

  /// 在 [level] 等级时已开放的工具编号。
  Set<String> unlockedAt(int level) => {
        for (final t in tools)
          if (isUnlocked(t, level)) t.id,
      };

  /// 从 [before] 升到 [after] 级新开放的工具（只增不减；等级未升则为空）。
  List<MathTool> newlyUnlocked(int before, int after) => [
        for (final t in tools)
          if (!isUnlocked(t, before) && isUnlocked(t, after)) t,
      ];

  /// 工具只在所属单元的关卡内可用，且须已开放。
  bool usableIn(MathTool tool, int unitNo, int level) =>
      tool.unitNo == unitNo && isUnlocked(tool, level);

  /// 首次开放提示（纯界面，不新增数据）。
  String unlockNotice(MathTool tool) => '新工具已开放：${tool.name}';

  /// 未开放时的锁定提示。
  String lockedHint(MathTool tool) => '升到 ${tool.requiredLevel} 级开放';
}
