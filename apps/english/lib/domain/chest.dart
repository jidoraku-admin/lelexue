/// 宝箱：装饰类小概率随机掉落（WBS 14.5，英语-63）。
///
/// 依据 docs/product/english-reward-design.md §4、决定 0027：
/// 只掉装饰类内容，不掉学习能力类奖励；不付费、不用积分、无保底；概率公开。
/// 随机数由调用方注入（[roll]），本文件不读时钟也不自带随机源，便于测试与审计。
library;

/// 宝箱中的一件装饰及其权重（正整数）。
class ChestEntry {
  const ChestEntry({required this.decorationId, required this.weight})
    : assert(weight > 0);

  final String decorationId;
  final int weight;
}

/// 公开概率条目：应用内向孩子与家长展示。
class ChestOdds {
  const ChestOdds({required this.decorationId, required this.probability});

  final String decorationId;
  final double probability;
}

class ChestResult {
  const ChestResult({required this.decorationId, required this.isNew});

  final String decorationId;

  /// 是否为新获得；已拥有时只提示「已收藏」，不补偿、不保底。
  final bool isNew;
}

int _totalWeight(List<ChestEntry> pool) =>
    pool.fold(0, (sum, e) => sum + e.weight);

/// 应用内公开的概率表，与实际抽取使用同一份权重，概率之和为 1。
List<ChestOdds> publicOdds(List<ChestEntry> pool) {
  final total = _totalWeight(pool);
  if (total == 0) return const [];
  return [
    for (final e in pool)
      ChestOdds(decorationId: e.decorationId, probability: e.weight / total),
  ];
}

/// 宝箱的触发条件：只在单元 Boss 首次通过时给一个，不可购买、不可用积分兑换。
/// [alreadyOpened] 为已开启宝箱的单元，同一单元只给一次。
bool chestGranted({required String unit, required Set<String> alreadyOpened}) =>
    !alreadyOpened.contains(unit);

/// 开启宝箱。[roll] 取值 [0, 总权重)，由调用方的随机源提供；越界会抛出 [RangeError]。
/// 池为空时返回 null。
ChestResult? openChest({
  required List<ChestEntry> pool,
  required Set<String> owned,
  required int roll,
}) {
  final total = _totalWeight(pool);
  if (total == 0) return null;
  RangeError.checkValueInInterval(roll, 0, total - 1, 'roll');
  var acc = 0;
  for (final e in pool) {
    acc += e.weight;
    if (roll < acc) {
      return ChestResult(
        decorationId: e.decorationId,
        isNew: !owned.contains(e.decorationId),
      );
    }
  }
  return null;
}
