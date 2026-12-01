// 数学下一座岛入口与等级解锁（#241 设计草案，Q1 推荐 / Q2 推荐）。
//
// Q1：岛屿按「等级达到门槛」解锁；解锁结果一经达到不回退（经验只增不减）。
// Q2：解锁后只开放岛屿入口页与向导介绍，不开放该岛关卡内容。
// 解锁表为后台配置占位值（岛屿编号 → 所需等级），代码中不作定稿数值。
// 中事归属：解锁门槛由项目总监定稿；定稿前以下表为占位。

/// 岛屿（对应一个教材单元）。
class Island {
  const Island({required this.id, required this.unit, required this.name});

  /// 岛屿编号，从 1 开始，按教材单元顺序排列。
  final int id;

  /// 教材单元序号。
  final int unit;

  /// 单元名称（与 docs/product/math-design-v0.1-draft.md 第 1 节一致）。
  final String name;
}

/// 已知岛屿。本次只实现第 1、2 岛；其余岛待核对后再加。
const List<Island> mathIslands = [
  Island(id: 1, unit: 1, name: '观察物体'),
  Island(id: 2, unit: 2, name: '混合运算'),
];

/// 占位解锁表：岛屿编号 → 所需等级。第 1 岛 1 级即开放。
const Map<int, int> placeholderIslandUnlockLevels = {1: 1, 2: 2};

class IslandUnlockTable {
  const IslandUnlockTable([this.requiredLevels = placeholderIslandUnlockLevels]);

  /// 岛屿编号 → 所需等级；不在表中的岛屿视为无入口，不可进入。
  final Map<int, int> requiredLevels;

  /// 所需等级；岛屿不在表中时返回 null。
  int? requiredLevelOf(int islandId) => requiredLevels[islandId];

  /// 当前等级是否已达到岛屿门槛。
  bool isOpen(int islandId, int level) {
    final required = requiredLevels[islandId];
    return required != null && level >= required;
  }

  /// 当前等级下已开放的岛屿编号（升序）。
  List<int> openedIslands(int level) {
    final ids = requiredLevels.keys.where((id) => isOpen(id, level)).toList()
      ..sort();
    return ids;
  }

  /// 相对 [announced]（已提示过的岛屿）新开放的岛屿编号（升序）。
  /// 用于「新岛屿已开放」只提示一次。
  List<int> newlyOpened(Set<int> announced, int level) =>
      openedIslands(level).where((id) => !announced.contains(id)).toList();
}
