import 'dart:math';

import 'package:shared/game_kit/game_kit.dart' as kit;

import 'game_kit_bridge.dart' show EnglishKitScorer;

/// 棋盘上的一张牌：英文词或中文义，同一 [pairId] 的两张互为一对。
class MatchCard {
  const MatchCard({
    required this.pairId,
    required this.isEnglish,
    required this.label,
    required this.audioId,
    this.img = '',
  });

  final String pairId;
  final bool isEnglish;
  final String label;
  final String audioId;
  final String img;
}

/// 一对词（数据给出）。
class MatchPair {
  const MatchPair({
    required this.id,
    required this.en,
    required this.zh,
    this.img = '',
    this.audioId = '',
    this.group = '',
  });

  /// 近义组（如 mum/mother）：同一组的词对不放进同一盘棋，中文太像孩子会混（EN-T-477）。空表示不分组。
  final String group;

  final String id;
  final String en;
  final String zh;
  final String img;
  final String audioId;
}

/// 按顺序取 [n] 对，同一近义组（[MatchPair.group] 非空）只取第一个；
/// 不同组的词对不够 [n] 时，宁可少于 [n]（[strict] 为 true），否则才用被跳过的补足。
List<MatchPair> pickDistinctGroups(
  List<MatchPair> ordered,
  int n, {
  bool strict = false,
}) {
  final groups = <String>{};
  final picked = <MatchPair>[], skipped = <MatchPair>[];
  for (final p in ordered) {
    if (p.group.isNotEmpty && !groups.add(p.group)) {
      skipped.add(p);
    } else {
      picked.add(p);
    }
  }
  final out = picked.take(n).toList();
  if (!strict) out.addAll(skipped.take(n - out.length));
  return out;
}

/// 点牌的结果。
enum MatchTap { selected, deselected, cleared, wrong, ignored }

/// 消除配对一局（R6）：纯 Dart。棋盘 rows×cols，每对词的两张牌随机散放；
/// 点中英搭档即消除并读音；清空棋盘完成一关。
/// 选错只取消选择、不扣分；连续选错 2 次降档：选中一张牌后高亮它的搭档。
class MatchClearRound {
  MatchClearRound({
    required List<MatchPair> pairs,
    required this.rows,
    required this.cols,
    int seed = 0,
  }) : assert((rows * cols).isEven && rows > 0 && cols > 0) {
    if (pairs.length < rows * cols ~/ 2) {
      throw ArgumentError('词对不足以铺满 $rows×$cols 棋盘');
    }
    final rng = Random(seed);
    final chosen = [...pairs]..shuffle(rng);
    final use = pickDistinctGroups(chosen, rows * cols ~/ 2);
    // 每对的两张牌随机散在棋盘上（EN-T-507：不再成对相邻），点任意中英搭档即可消除；
    // 最多重排 20 次，尽量让配成对的两张不挨着。
    final cards = <MatchCard>[];
    for (final p in use) {
      final audio = p.audioId.isEmpty ? p.en : p.audioId;
      cards
        ..add(
          MatchCard(
            pairId: p.id,
            isEnglish: true,
            label: p.en,
            audioId: audio,
            img: p.img,
          ),
        )
        ..add(
          MatchCard(
            pairId: p.id,
            isEnglish: false,
            label: p.zh,
            audioId: audio,
            img: p.img,
          ),
        );
    }
    List<MatchCard> best = cards;
    var bestAdj = 1 << 30;
    for (var t = 0; t < 20; t++) {
      final trial = [...cards]..shuffle(rng);
      var adj = 0;
      for (var i = 0; i < trial.length; i++) {
        for (var j = i + 1; j < trial.length; j++) {
          if (trial[i].pairId != trial[j].pairId) continue;
          final ar = i ~/ cols, ac = i % cols, br = j ~/ cols, bc = j % cols;
          if ((ar - br).abs() + (ac - bc).abs() == 1) adj++;
        }
      }
      if (adj < bestAdj) {
        bestAdj = adj;
        best = trial;
      }
      if (adj == 0) break;
    }
    final cells = best;
    board = List.unmodifiable(cells);
  }

  static const int downgradeAfter = 2;

  final int rows;
  final int cols;
  late final List<MatchCard> board;
  final EnglishKitScorer scorer = EnglishKitScorer();
  final Set<int> cleared = {};
  final List<String> learned = [];

  /// 与 [learned] 一一对应的中文释义（结算「学到了」用）。
  final List<String> learnedZh = [];

  int? selected;
  int wrongStreak = 0;
  int totalWrong = 0;
  bool simplified = false;
  bool justSimplified = false;

  int get totalPairs => rows * cols ~/ 2;
  int get clearedPairs => cleared.length ~/ 2;
  bool get isFinished => cleared.length == board.length;

  bool adjacent(int a, int b) {
    final ar = a ~/ cols, ac = a % cols, br = b ~/ cols, bc = b % cols;
    return (ar - br).abs() + (ac - bc).abs() == 1;
  }

  /// 降档后：选中一张牌时，它的搭档下标（用于高亮）；否则 null。
  int? get hint {
    final s = selected;
    if (!simplified || s == null) return null;
    for (var i = 0; i < board.length; i++) {
      if (i != s &&
          !cleared.contains(i) &&
          board[i].pairId == board[s].pairId) {
        return i;
      }
    }
    return null;
  }

  MatchTap tap(int i) {
    if (i < 0 || i >= board.length || cleared.contains(i) || isFinished) {
      return MatchTap.ignored;
    }
    justSimplified = false;
    final s = selected;
    if (s == null) {
      selected = i;
      return MatchTap.selected;
    }
    if (s == i) {
      selected = null;
      return MatchTap.deselected;
    }
    final a = board[s], b = board[i];
    final samePair = a.pairId == b.pairId && a.isEnglish != b.isEnglish;
    scorer.call(
      kit.GameAnswer(itemId: a.pairId, correct: samePair, durationMs: 0),
    );
    selected = null;
    if (samePair) {
      cleared
        ..add(s)
        ..add(i);
      learned.add(a.isEnglish ? a.label : b.label);
      learnedZh.add(a.isEnglish ? b.label : a.label);
      wrongStreak = 0;
      return MatchTap.cleared;
    }
    wrongStreak++;
    totalWrong++;
    if (wrongStreak >= downgradeAfter && !simplified) {
      simplified = true;
      justSimplified = true;
    }
    return MatchTap.wrong;
  }
}
