/// Boss 通过后解锁装饰与地图区域（WBS 14.4，英语-63）。
///
/// 依据 docs/product/english-reward-design.md §2：地图装饰「单元 Boss 通过后解锁」；
/// 游戏设计 §8.5：装饰只通过掌握进度解锁，不付费，不随机。
/// 解锁结果只由「已通过 Boss 的单元」决定，同输入同输出；纯逻辑，不读时钟。
library;

/// 单元 Boss 通过后给予的奖励（装饰 ID 与下一区域 ID 由内容配置提供）。
class BossReward {
  const BossReward({
    required this.unit,
    required this.decorationIds,
    this.areaId,
  });

  final String unit;

  /// 区域内的建筑、植物、灯饰等装饰（固定清单，不抽取）。
  final List<String> decorationIds;

  /// 通过后开放的地图区域；没有则为 null。
  final String? areaId;
}

class BossUnlocks {
  const BossUnlocks({required this.decorationIds, required this.areaIds});

  final Set<String> decorationIds;
  final Set<String> areaIds;
}

/// [rewards] 为各单元的固定奖励配置；[passedUnits] 为已通过 Boss 的单元。
/// 未通过的单元不解锁任何内容；重复传入同一单元不会重复解锁。
BossUnlocks unlocksForPassedBosses({
  required List<BossReward> rewards,
  required Set<String> passedUnits,
}) {
  final decorations = <String>{};
  final areas = <String>{};
  for (final r in rewards) {
    if (!passedUnits.contains(r.unit)) continue;
    decorations.addAll(r.decorationIds);
    if (r.areaId != null) areas.add(r.areaId!);
  }
  return BossUnlocks(decorationIds: decorations, areaIds: areas);
}

/// 本次通过某单元 Boss 新增解锁的内容（已拥有的不重复提示）。
BossUnlocks newlyUnlockedByBoss({
  required List<BossReward> rewards,
  required Set<String> passedBefore,
  required String unit,
}) {
  final before = unlocksForPassedBosses(
    rewards: rewards,
    passedUnits: passedBefore,
  );
  final after = unlocksForPassedBosses(
    rewards: rewards,
    passedUnits: {...passedBefore, unit},
  );
  return BossUnlocks(
    decorationIds: after.decorationIds.difference(before.decorationIds),
    areaIds: after.areaIds.difference(before.areaIds),
  );
}
