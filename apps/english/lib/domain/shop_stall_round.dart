import 'package:shared/game_kit/engines.dart' as kit;
import 'package:shared/game_kit/game_kit.dart' as kit;

import 'game_kit_bridge.dart' show EnglishKitScorer;

/// 货架上的一种货物。
class ShopStallGood {
  const ShopStallGood({
    required this.id,
    required this.label,
    this.zh = '',
    this.price = 0,
  });
  final String id;
  final String label;
  final String zh;

  /// 单价（元），0 表示不标价。
  final int price;
}

/// 一张顾客订单：要几件什么货，并带一句要说的句型。
class ShopStallOrder {
  const ShopStallOrder({
    required this.customer,
    required this.sentence,
    required this.wants,
    required this.shelf,
    this.audioId = '',
  });

  final String customer;

  /// 顾客的话，也是摆对后读出的句型，如「Two apples, please.」。
  final String sentence;

  /// 货物 id → 件数。
  final Map<String, int> wants;
  final List<ShopStallGood> shelf;
  final String audioId;

  /// 本单应收的钱（元）：各货单价 × 件数；货架没标价则为 0。
  int get total => wants.entries.fold(
    0,
    (a, e) => a + e.value * shelf.firstWhere((g) => g.id == e.key).price,
  );

  int get totalCount => wants.values.fold(0, (a, b) => a + b);
}

/// 摆摊一局（R4）：纯 Dart。每张订单一个共通 DragBuildEngine，柜台格为槽、货物为块。
/// 摆错可无限重摆不扣分；同一单连续摆错 2 次自动降档（货架只留订单里要的货），降档后后面的单也只留要的货。
class ShopStallRound {
  ShopStallRound({required List<ShopStallOrder> orders, this.seed = 0})
    : orders = List.unmodifiable(orders) {
    if (orders.isEmpty) throw ArgumentError('至少一张订单');
    _startOrder();
  }

  static const int downgradeAfter = 2;

  final List<ShopStallOrder> orders;
  final int seed;
  final EnglishKitScorer scorer = EnglishKitScorer();

  int index = 0;
  bool simplified = false;
  bool justSimplified = false;
  int wrongInOrder = 0;
  int totalWrong = 0;
  final List<ShopStallOrder> learned = [];
  late kit.DragBuildEngine engine;

  ShopStallOrder get current => orders[index];
  bool get orderDone => engine.completed;
  bool get isFinished => index >= orders.length - 1 && orderDone;
  int get total => orders.length;

  /// 部件 id 形如 `apple#0`，同一种货可有多件。
  static String goodOf(String partId) => partId.split('#').first;

  void _startOrder() {
    final o = orders[index];
    final parts = <kit.DragPart>[];
    for (final g in o.shelf) {
      final need = o.wants[g.id] ?? 0;
      if (simplified && need == 0) continue;
      // 要的货备足件数；干扰货各给一件。
      final n = need > 0 ? need : 1;
      for (var k = 0; k < n; k++) {
        parts.add(kit.DragPart(id: '${g.id}#$k', kind: 'good', label: g.label));
      }
    }
    final slots = o.totalCount;
    engine = kit.DragBuildEngine();
    engine.start(
      kit.DragBuildConfig(
        onAnswer: scorer.call,
        id: '${o.customer}-$index',
        layout: kit.BuildLayout.grid,
        slots: [
          for (var i = 0; i < slots; i++)
            kit.DragSlot(
              id: 'c$i',
              acceptsKind: const {'good'},
              row: 0,
              col: i,
            ),
        ],
        parts: parts,
        judge: (pl) {
          final got = <String, int>{};
          for (final p in pl.values) {
            got[goodOf(p)] = (got[goodOf(p)] ?? 0) + 1;
          }
          final ok =
              pl.length == slots &&
              got.length == o.wants.length &&
              o.wants.entries.every((e) => got[e.key] == e.value);
          return kit.JudgeResult(correct: ok);
        },
        lockCorrect: false,
        allowHints: true,
        shuffleSeed: seed + index,
      ),
    );
    wrongInOrder = 0;
  }

  /// 点「检查」（纯逻辑入口，测试用）。返回本次是否摆对。
  bool submit() => noteResult(engine.submit().completed);

  /// 记录一次已提交的结果。返回本次是否摆对。
  bool noteResult(bool completed) {
    justSimplified = false;
    if (completed) {
      learned.add(current);
      return true;
    }
    wrongInOrder++;
    totalWrong++;
    if (wrongInOrder >= downgradeAfter && !simplified) {
      simplified = true;
      justSimplified = true;
      _startOrder();
    }
    return false;
  }

  /// 进入下一单；最后一单无变化。
  void next() {
    if (!orderDone || index >= orders.length - 1) return;
    index++;
    _startOrder();
  }
}
