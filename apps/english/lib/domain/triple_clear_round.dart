import 'dart:math';

import 'package:shared/game_kit/game_kit.dart' as kit;

import 'game_kit_bridge.dart' show EnglishKitScorer;
import 'match_clear_round.dart' show MatchPair;

/// 三合一消除的牌面种类：词、图、读音。
enum TripleKind { word, picture, sound }

/// 一张牌：同一 [pairId] 的词、图、读音三张凑一组才消。
class TripleCard {
  const TripleCard({
    required this.pairId,
    required this.kind,
    required this.label,
    required this.audioId,
    this.img = '',
  });

  final String pairId;
  final TripleKind kind;
  final String label;
  final String audioId;
  final String img;
}

/// 取牌/放回的结果。
enum TripleMove { picked, cleared, putBack, full, ignored }

/// 三合一消除一局（EN-T-394 ①）：纯 Dart。
/// 牌分成若干堆，每堆只有最上面一张能取；取到托盘里，托盘里词、图、读音三张同组即消除并读音。
/// 托盘满了不算失败：点托盘里的牌可以放回原来那一堆。不限时、不扣分、不会输。
/// 第一关 3 组共 9 张（[defaultGroups]）。
class TripleClearRound {
  TripleClearRound({
    required List<MatchPair> pairs,
    int groups = defaultGroups,
    this.trayCapacity = 6,
    int pileCount = 3,
    int seed = 0,
    this.keepOrder = false,
  }) {
    if (groups <= 0 || pileCount <= 0 || trayCapacity < 3) {
      throw ArgumentError('参数不合法');
    }
    if (pairs.length < groups) {
      throw ArgumentError('词不足 $groups 组');
    }
    // 给了课号时 pairs 已按「本课在前」排好：取前 groups 组；没排过的整体打乱后取。
    final rng = Random(seed);
    final use = (keepOrder ? [...pairs] : ([...pairs]..shuffle(rng)))
        .take(groups)
        .toList();
    final all = <TripleCard>[];
    for (final p in use) {
      final audio = p.audioId.isEmpty ? p.en : p.audioId;
      for (final k in TripleKind.values) {
        all.add(
          TripleCard(
            pairId: p.id,
            kind: k,
            label: p.en,
            audioId: audio,
            img: p.img,
          ),
        );
      }
    }
    // 换牌序直到这一局「有一条不走弯路的玩法」（EN-T-485：不出死局，也让满星拿得到）：
    // 先找走弯路为 0 的牌序，找不到就退而求其次找能通关的，最多试 60 次。
    var built = <List<int>>[];
    var best = <List<int>>[];
    var bestLevel = -1;
    for (var attempt = 0; attempt < 60 && bestLevel < 2; attempt++) {
      all.shuffle(rng);
      built = List.generate(pileCount, (_) => <int>[]);
      for (var i = 0; i < all.length; i++) {
        built[i % pileCount].add(i);
      }
      final level = _find(all, built, const [], 0, trayCapacity, true) != null
          ? 2
          : (_find(all, built, const [], 0, trayCapacity, false) != null
                ? 1
                : 0);
      if (level > bestLevel) {
        bestLevel = level;
        best = [for (final p in built) [...p]];
      }
    }
    built = best;
    solvableDeal = bestLevel >= 1;
    perfectDeal = bestLevel >= 2;
    piles = built;
    cards = List.unmodifiable(all);
    _home = {
      for (var p = 0; p < pileCount; p++)
        for (final i in built[p]) i: p,
    };
  }

  /// 这一局的牌序确认能通关（搜索验证过；60 次都没找到时为 false）。
  late final bool solvableDeal;

  /// 这一局存在一条没有放回、没有放着同组牌不取、托盘里不超过两组散牌的玩法（满星拿得到）。
  late final bool perfectDeal;

  /// [pairs] 已经按「本课在前」排好，不要再打乱。
  final bool keepOrder;

  /// 在当前局面下找下一步：返回 (牌下标, 是不是「放回」)。[strict] 时只走不弯路的步子。找不到返回 null。
  /// 纯搜索，不改牌局；用于出牌序时验证，也用于卡住时给提示。
  static (int, bool)? _find(
    List<TripleCard> cards,
    List<List<int>> piles,
    List<int> tray,
    int cleared,
    int capacity,
    bool strict, [
    Map<int, int>? homeOf,
  ]) {
    // 放回的牌回到原来那一堆；开局时托盘是空的，原堆就是现在所在的堆。
    final home = homeOf ??
        <int, int>{
          for (var p = 0; p < piles.length; p++)
            for (final i in piles[p]) i: p,
        };
    final seen = <String>{};
    (int, bool)? first;
    bool go(List<List<int>> ps, List<int> tr, int clr, bool top) {
      if (clr == cards.length) return true;
      final key =
          '${ps.map((p) => p.join(',')).join('|')}#${([...tr]..sort()).join(',')}';
      if (!seen.add(key)) return false;
      final pickable = [
        for (var p = 0; p < ps.length; p++)
          if (ps[p].isNotEmpty) p,
      ];
      final matching = [
        for (final p in pickable)
          if (tr.any((t) =>
              cards[t].pairId == cards[ps[p].last].pairId &&
              cards[t].kind != cards[ps[p].last].kind))
            p,
      ];
      for (final p in (strict && matching.isNotEmpty ? matching : pickable)) {
        if (tr.length >= capacity) break;
        final c = ps[p].last;
        final nt = [...tr, c];
        final same = nt.where((t) => cards[t].pairId == cards[c].pairId);
        final nps = [for (final x in ps) [...x]]..[p].removeLast();
        if (same.length == 3) {
          final rest = nt.where((t) => cards[t].pairId != cards[c].pairId);
          if (go(nps, rest.toList(), clr + 3, false)) {
            if (top) first = (c, false);
            return true;
          }
        } else {
          if (strict && nt.map((t) => cards[t].pairId).toSet().length >= 3) {
            continue;
          }
          if (go(nps, nt, clr, false)) {
            if (top) first = (c, false);
            return true;
          }
        }
      }
      // 放回只在托盘满时才有意义；严格模式不放回。
      if (!strict && tr.length >= capacity) {
        for (final t in tr) {
          final h = home[t];
          if (h == null) continue;
          final nps = [for (final x in ps) [...x]]..[h].add(t);
          if (go(nps, tr.where((x) => x != t).toList(), clr, false)) {
            if (top) first = (t, true);
            return true;
          }
        }
      }
      return false;
    }

    return go(piles, tray, cleared, true) ? (first ?? (-1, false)) : null;
  }

  /// 卡住时的建议：先找不走弯路的取牌，没有再找放回。返回 (牌下标, 是不是「放回」)；已经通关返回 null。
  (int, bool)? get suggestion {
    if (isFinished) return null;
    final s = _find(cards, piles, tray, cleared.length, trayCapacity, true, _home) ??
        _find(cards, piles, tray, cleared.length, trayCapacity, false, _home);
    return (s == null || s.$1 < 0) ? null : s;
  }

  static const int defaultGroups = 3;

  final int trayCapacity;
  late final List<TripleCard> cards;

  /// 每堆的牌下标，末尾是最上面（可取）的一张。
  late final List<List<int>> piles;
  late final Map<int, int> _home;

  /// 托盘里的牌下标，按取牌顺序。
  final List<int> tray = [];
  final Set<int> cleared = {};
  final List<String> learned = [];
  final EnglishKitScorer scorer = EnglishKitScorer();

  int putBacks = 0;

  /// 本可以取同组牌却去取了别的牌（EN-T-485：乱点要扣分；手上没有同组牌可取的取牌不算）。
  int avoidablePicks = 0;

  /// 一次就对的组数不看这个，只看「走弯路」的次数：放回 + 本可凑组却取了别的牌。
  int get misses => putBacks + avoidablePicks + overloadPicks;

  /// 托盘里同时摊着三组以上散牌的取牌次数（EN-T-485：一次只摆一两组；没有同组牌可取、必须换牌时也算，所以出牌序时保证有不弯路的走法）。
  int overloadPicks = 0;

  int get totalGroups => cards.length ~/ 3;
  int get clearedGroups => cleared.length ~/ 3;
  bool get isFinished => cleared.length == cards.length;

  /// 现在能取的牌（每堆最上面一张）。
  List<int> get pickable => [
    for (final p in piles)
      if (p.isNotEmpty) p.last,
  ];

  /// 提示：托盘里已有牌时，能取到的同组牌下标；没有则 null。
  int? get hint {
    for (final t in tray) {
      for (final i in pickable) {
        if (cards[i].pairId == cards[t].pairId &&
            tray.every((x) => cards[x].kind != cards[i].kind)) {
          return i;
        }
      }
    }
    return null;
  }

  /// 取牌 [i] 进托盘；不是最上面一张返回 ignored，托盘已满返回 full。
  TripleMove pick(int i) {
    if (isFinished) return TripleMove.ignored;
    final pile = piles.indexWhere((p) => p.isNotEmpty && p.last == i);
    if (pile < 0) return TripleMove.ignored;
    if (tray.length >= trayCapacity) return TripleMove.full;
    if (hint != null) {
      final ok = tray.any((t) => cards[t].pairId == cards[i].pairId);
      if (!ok) avoidablePicks++;
    }
    piles[pile].removeLast();
    tray.add(i);
    final id = cards[i].pairId;
    final same = tray.where((t) => cards[t].pairId == id).toList();
    if (same.length < 3 && tray.map((t) => cards[t].pairId).toSet().length >= 3) {
      overloadPicks++;
    }
    final kinds = same.map((t) => cards[t].kind).toSet();
    if (same.length == 3 && kinds.length == 3) {
      for (final t in same) {
        tray.remove(t);
        cleared.add(t);
      }
      learned.add(cards[i].label);
      scorer.call(kit.GameAnswer(itemId: id, correct: true, durationMs: 0));
      return TripleMove.cleared;
    }
    return TripleMove.picked;
  }

  /// 把托盘里的牌 [i] 放回原来那一堆最上面。
  TripleMove putBack(int i) {
    if (!tray.remove(i)) return TripleMove.ignored;
    piles[_home[i]!].add(i);
    putBacks++;
    return TripleMove.putBack;
  }
}

/// 结算用的「一次就对」组数（EN-T-505）：走弯路越多星越少，但全清了至少 1 星（不再「全做完却 0 星」）。
int tripleClearFirstTry({required int total, required int misses}) =>
    (total - misses).clamp((total * 0.3).ceil(), total);
