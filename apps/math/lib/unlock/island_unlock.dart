// 数学岛屿解锁（#3，承接 #241 设计草案；总监 2026-12-01 #68 定稿：
// Q1 等级达到门槛即开放下一座岛入口；Q2 只开放入口页与向导介绍，不做关卡内容）。
//
// 解锁表为后台配置的占位值：第 2 岛需要等级 2。代码中不写死为定稿数值，
// 后续由 [IslandUnlockTable] 的构造参数接管。等级只增不减，解锁一经达到不回退。

class Island {
  const Island({
    required this.number,
    required this.name,
    required this.unitNo,
  });

  /// 岛屿编号（与教材单元顺序对应的岛序号）。
  final int number;

  /// 岛屿名称（设计草案 v0.1.1 单元目录）。
  final String name;

  /// 对应教材单元号。
  final int unitNo;
}

/// 已知岛屿。第 1 岛已开放（无门槛）；第 2 岛「混合运算」入口见 #241。
const List<Island> mathIslands = [
  Island(number: 1, name: '观察物体', unitNo: 1),
  Island(number: 2, name: '混合运算', unitNo: 2),
];

class IslandUnlockTable {
  /// 占位值：岛屿编号 → 所需等级。未列出的岛视为无门槛（已开放）。
  const IslandUnlockTable([this.requiredLevel = const {1: 1, 2: 2}]);

  final Map<int, int> requiredLevel;

  /// 岛屿所需等级；未配置时返回 1。
  int levelFor(int islandNumber) => requiredLevel[islandNumber] ?? 1;

  /// 在 [level] 等级时该岛是否已开放。
  bool isUnlocked(int islandNumber, int level) =>
      level >= levelFor(islandNumber);

  /// 岛屿编号集合，用于比较解锁前后的变化。
  Set<int> unlockedAt(int level) => {
        for (final island in mathIslands)
          if (isUnlocked(island.number, level)) island.number,
      };
}
