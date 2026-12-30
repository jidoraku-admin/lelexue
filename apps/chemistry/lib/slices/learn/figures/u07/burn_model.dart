// 燃烧条件（课本 P166–P167，书页 159–160）：可燃物、氧气（或空气）、温度达到着火点，三者同时具备。
// 白磷着火点低，红磷较高（课本 P167 表）；示意温度只表示「够不够到着火点」，不标具体数值。

enum Item { whiteP, redP, whitePInWater }

class BurnState {
  const BurnState({required this.hot, required this.oxygen});

  /// 热水把铜片烧热到白磷着火点以上、红磷着火点以下。
  final bool hot;

  /// 水下白磷是否通入氧气。
  final bool oxygen;
}

class BurnResult {
  const BurnResult(this.burns, this.why);
  final bool burns;
  final String why;
}

/// 每个物品在当前状态下是否燃烧，以及缺哪个条件。
BurnResult burnOf(Item item, BurnState s) {
  switch (item) {
    case Item.whiteP:
      // 铜片上，与空气接触；温度够白磷的着火点。
      return s.hot
          ? const BurnResult(true, '可燃物 ✓　接触空气 ✓　温度达到着火点 ✓')
          : const BurnResult(false, '温度没有达到着火点');
    case Item.redP:
      // 同样在铜片上，但红磷着火点更高，热水温度不够。
      return const BurnResult(false, '温度没有达到红磷的着火点（比白磷高）');
    case Item.whitePInWater:
      if (!s.hot) return const BurnResult(false, '温度没有达到着火点，也没有氧气');
      return s.oxygen
          ? const BurnResult(true, '通入氧气后：可燃物 ✓　氧气 ✓　温度 ✓')
          : const BurnResult(false, '水下没有氧气（空气），不燃烧');
  }
}

int conditionsMet(Item item, BurnState s) {
  final hotEnough = item == Item.redP ? false : s.hot;
  final o2 = item == Item.whitePInWater ? s.oxygen : true;
  return 1 + (hotEnough ? 1 : 0) + (o2 ? 1 : 0);
}
