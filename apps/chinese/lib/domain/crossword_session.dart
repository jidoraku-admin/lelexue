// CH-138 第二阶段：交叉填字会话（纯 Dart）。
// 两个词在共有的一个字处十字相交；交叉处的字已给出，其余格子空着，
// 从下面的字里选一个填进当前格。填对锁定，填错退回。无计时、不扣分。

import 'package:shared/game_kit/game_kit.dart';

/// 十字相交的两个词：[across] 横排、[down] 竖排，在 [across] 第 [ai] 字、[down] 第 [di] 字处相交。
class CrossPair {
  const CrossPair(this.across, this.down, this.ai, this.di);
  final String across;
  final String down;
  final int ai;
  final int di;
}

/// 从词表里找出能十字相交（有共同字、且不是同一个词）的词对，按轮次轮转。
CrossPair? pickCrossPair(List<String> words, int round) {
  final pairs = <CrossPair>[];
  for (var i = 0; i < words.length; i++) {
    for (var j = 0; j < words.length; j++) {
      if (i == j) continue;
      final a = words[i].runes.map(String.fromCharCode).toList();
      final b = words[j].runes.map(String.fromCharCode).toList();
      for (var x = 0; x < a.length; x++) {
        final y = b.indexOf(a[x]);
        if (y >= 0) {
          pairs.add(CrossPair(words[i], words[j], x, y));
          break;
        }
      }
    }
  }
  if (pairs.isEmpty) return null;
  return pairs[round % pairs.length];
}

/// 一局取至多 [maxPairs] 组互不重复用词的交叉词对（每个词一条线索，三组即 6 题），
/// 起点按 [round] 轮转；词不够时少于 [maxPairs] 组。
List<CrossPair> pickCrossPairs(
  List<String> words,
  int round, {
  int maxPairs = 3,
}) {
  final out = <CrossPair>[];
  var pool = List<String>.of(words);
  for (var k = 0; k < maxPairs; k++) {
    final p = pickCrossPair(pool, round);
    if (p == null) break;
    out.add(p);
    pool = [
      for (final w in pool)
        if (w != p.across && w != p.down) w,
    ];
  }
  return out;
}

class CrossCell {
  const CrossCell(this.row, this.col, this.char, {this.given = false});
  final int row;
  final int col;
  final String char;
  final bool given;
}

enum CrossOutcome { filled, bounced, ignored }

/// 交叉填字线索（CH-142）：线索必须只对应 [words] 里的一个词。
/// 课本解析只在「只提到本词、没提到词表里别的词」时才用（本词遮成「□」）；
/// 否则（解析同时提到另一个词，如「汽笛」「风笛」共用一句）改用字数＋首字（＋末字）提示。
String crosswordClue(
  String w,
  Map<String, String> explanations,
  List<String> words,
) {
  final n = w.runes.length;
  final e = explanations[w];
  if (e != null && e.trim().isNotEmpty) {
    var first = e.split(RegExp('[。！？]')).first.trim();
    final mentionsOther = words.where((o) => o != w).any(first.contains);
    if (first.isNotEmpty && first.contains(w) && !mentionsOther) {
      first = first.replaceAll(w, '□' * n);
      return first.runes.length > 28
          ? '${String.fromCharCodes(first.runes.take(28))}…'
          : first;
    }
  }
  final cs = w.runes.map(String.fromCharCode).toList();
  final sameHead = words.where((o) {
    final oc = o.runes.map(String.fromCharCode).toList();
    return o != w && oc.length == n && oc.first == cs.first;
  });
  final head = '$n 个字的词，第一个字是「${cs.first}」';
  return sameHead.isEmpty ? head : '$head，最后一个字是「${cs.last}」';
}

class CrosswordSession {
  CrosswordSession(this.pair, this.onAnswer, {List<int>? order}) {
    final a = pair.across.runes.map(String.fromCharCode).toList();
    final d = pair.down.runes.map(String.fromCharCode).toList();
    if (a[pair.ai] != d[pair.di]) throw ArgumentError('交叉处必须是同一个字');
    for (var c = 0; c < a.length; c++) {
      cells.add(CrossCell(pair.di, c, a[c], given: c == pair.ai));
    }
    for (var r = 0; r < d.length; r++) {
      if (r == pair.di) continue;
      cells.add(CrossCell(r, pair.ai, d[r]));
    }
    bank = [
      for (final c in cells)
        if (!c.given) c.char,
    ];
    final o = order ?? (List<int>.generate(bank.length, (i) => i)..shuffle());
    if (o.length != bank.length || o.toSet().length != o.length) {
      throw ArgumentError('order 必须是待填字下标的一个排列');
    }
    shownOrder = o;
    for (var i = 0; i < cells.length; i++) {
      if (cells[i].given) _filled.add(i);
    }
    _selected = _nextEmpty();
  }

  final CrossPair pair;
  final AnswerReporter onAnswer;
  final List<CrossCell> cells = [];
  late final List<String> bank;
  late final List<int> shownOrder;
  final Set<int> _filled = {};
  final Set<int> _usedBank = {};
  final Set<int> _missed = {};
  int? _selected;

  int? get selected => _selected;
  bool isFilled(int cell) => _filled.contains(cell);
  bool isBankUsed(int b) => _usedBank.contains(b);
  bool get isDone => _filled.length == cells.length;
  int get filledCount => _filled.length - 1;
  int get blankCount => cells.length - 1;

  /// 首次就填对的空格数（结算页星级用）。
  int get firstTryCorrect => blankCount - _missed.length;

  int? _nextEmpty() {
    for (var i = 0; i < cells.length; i++) {
      if (!_filled.contains(i)) return i;
    }
    return null;
  }

  /// 选中某个空格（已填的忽略）。
  void select(int cell) {
    if (cell < 0 || cell >= cells.length) {
      throw RangeError.index(cell, cells, 'cell');
    }
    if (!_filled.contains(cell)) _selected = cell;
  }

  /// 点下面第 [b] 个字，填进当前选中的格子。
  CrossOutcome tapBank(int b) {
    if (b < 0 || b >= bank.length) throw RangeError.index(b, bank, 'b');
    final s = _selected;
    if (isDone || s == null || _usedBank.contains(b)) {
      return CrossOutcome.ignored;
    }
    final ok = bank[b] == cells[s].char;
    onAnswer(
      GameAnswer(
        itemId: 'cross:${pair.across}/${pair.down}:${cells[s].char}',
        correct: ok,
        durationMs: 0,
      ),
    );
    if (!ok) {
      _missed.add(s);
      return CrossOutcome.bounced;
    }
    _filled.add(s);
    _usedBank.add(b);
    _selected = _nextEmpty();
    return CrossOutcome.filled;
  }
}
