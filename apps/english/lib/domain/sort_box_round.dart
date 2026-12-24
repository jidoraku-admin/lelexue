import 'dart:math';

import 'package:shared/game_kit/game_kit.dart' as kit;

import 'game_kit_bridge.dart' show EnglishKitScorer;

/// 一件待收纳的物品：属于某一类（食物、文具、家庭成员……）。
class SortItem {
  const SortItem({
    required this.id,
    required this.label,
    required this.category,
    this.img = '',
    this.audioId = '',
  });

  final String id;
  final String label;
  final String category;
  final String img;
  final String audioId;
}

/// 点物品的结果：对了收进盒子、点错弹回、被压住或已收走则忽略。
enum SortMove { stored, bounced, covered, ignored }

/// 听词收进盒子一局（EN-T-394 ②）：纯 Dart。
/// 物品分堆叠放，只有每堆最上面的能点。先听到一个词，点对应的物品，它就进所属类别的盒子，
/// 盒子显示「已收/总数」（如 5/6）；点错只弹回并给出提示，不扣分、不限时、不会输。
class SortBoxRound {
  SortBoxRound({
    required List<SortItem> items,
    int pileCount = 3,
    int seed = 0,
  }) {
    if (items.isEmpty || pileCount <= 0) throw ArgumentError('参数不合法');
    if (items.map((e) => e.id).toSet().length != items.length) {
      throw ArgumentError('物品 id 重复');
    }
    _rng = Random(seed);
    final all = [...items]..shuffle(_rng);
    this.items = List.unmodifiable(all);
    final built = List.generate(pileCount, (_) => <int>[]);
    for (var i = 0; i < all.length; i++) {
      built[i % pileCount].add(i);
    }
    piles = built;
    categories = List.unmodifiable({for (final it in all) it.category});
    _total = {
      for (final c in categories) c: all.where((e) => e.category == c).length,
    };
    _stored = {for (final c in categories) c: 0};
    _nextTarget();
  }

  late final Random _rng;
  late final List<SortItem> items;
  late final List<List<int>> piles;
  late final List<String> categories;
  late final Map<String, int> _total;
  late final Map<String, int> _stored;

  final Set<int> done = {};
  final List<String> learned = [];
  final EnglishKitScorer scorer = EnglishKitScorer();
  int bounces = 0;

  /// 现在要听的词对应的物品下标；全部收完为 null。
  int? target;

  bool get isFinished => done.length == items.length;

  /// 现在能点的物品（每堆最上面一件）。
  List<int> get pickable => [
    for (final p in piles)
      if (p.isNotEmpty) p.last,
  ];

  /// 盒子角标，如 3/6。
  String boxLabel(String category) =>
      '${_stored[category] ?? 0}/${_total[category] ?? 0}';

  bool boxFull(String category) => _stored[category] == _total[category];

  /// 提示：目标物品能点时就是它。
  int? get hint => target;

  void _nextTarget() {
    final left = pickable;
    target = left.isEmpty ? null : left[_rng.nextInt(left.length)];
  }

  /// 点物品 [i]。只有最上面一件能点；点到目标则收进盒子，点到别的弹回。
  SortMove tap(int i) {
    if (isFinished || target == null) return SortMove.ignored;
    if (done.contains(i)) return SortMove.ignored;
    final pile = piles.indexWhere((p) => p.isNotEmpty && p.last == i);
    if (pile < 0) return SortMove.covered;
    if (i != target) {
      bounces++;
      return SortMove.bounced;
    }
    piles[pile].removeLast();
    done.add(i);
    final it = items[i];
    _stored[it.category] = _stored[it.category]! + 1;
    learned.add(it.label);
    scorer.call(kit.GameAnswer(itemId: it.id, correct: true, durationMs: 0));
    _nextTarget();
    return SortMove.stored;
  }
}
