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
  }) {
    if (groups <= 0 || pileCount <= 0 || trayCapacity < 3) {
      throw ArgumentError('参数不合法');
    }
    if (pairs.length < groups) {
      throw ArgumentError('词不足 $groups 组');
    }
    final rng = Random(seed);
    final use = ([...pairs]..shuffle(rng)).take(groups).toList();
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
    all.shuffle(rng);
    final built = List.generate(pileCount, (_) => <int>[]);
    for (var i = 0; i < all.length; i++) {
      built[i % pileCount].add(i);
    }
    piles = built;
    cards = List.unmodifiable(all);
    _home = {
      for (var p = 0; p < pileCount; p++)
        for (final i in built[p]) i: p,
    };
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
    piles[pile].removeLast();
    tray.add(i);
    final id = cards[i].pairId;
    final same = tray.where((t) => cards[t].pairId == id).toList();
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
