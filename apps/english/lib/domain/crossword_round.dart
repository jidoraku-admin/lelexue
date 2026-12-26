/// 交叉填字（EN-T-396 第二阶段）：一个横词做主干，其余词竖着穿过主干的共用字母。
/// 看中文意思，从字母盘点字母填进当前词的下一个空格；不限时、不会输（点错只提示，首次答对的词数算星）。
class CrossWord {
  const CrossWord({required this.word, required this.zh});
  final String word;
  final String zh;
}

/// 摆好的一个词：[row]/[col] 为首格，[across] 为横向。
class PlacedWord {
  const PlacedWord(this.word, this.row, this.col, this.across);
  final CrossWord word;
  final int row;
  final int col;
  final bool across;
  int get length => word.word.length;
  (int, int) cell(int k) => across ? (row, col + k) : (row + k, col);
}

enum CrossMove { ignored, accepted, wrong, wordDone, finished }

/// 排版：最长词做横向主干，其余词依次竖向穿过主干；列不能与已用列相同或相邻，
/// 放不下的词跳过。最多 [maxWords] 个词，排不出交叉返回 null。
List<PlacedWord>? layoutCrossword(List<CrossWord> words, {int maxWords = 4}) {
  if (words.length < 2) return null;
  final sorted = [...words]..sort((a, b) => b.word.length - a.word.length);
  final spine = sorted.first;
  final usedCols = <int>[];
  final vertical = <({CrossWord w, int col, int idx})>[];
  for (final w in sorted.skip(1)) {
    if (vertical.length >= maxWords - 1) break;
    var placed = false;
    for (var j = 0; j < w.word.length && !placed; j++) {
      for (var i = 0; i < spine.word.length && !placed; i++) {
        if (spine.word[i] != w.word[j]) continue;
        if (usedCols.any((c) => (c - i).abs() <= 1)) continue;
        usedCols.add(i);
        vertical.add((w: w, col: i, idx: j));
        placed = true;
      }
    }
  }
  if (vertical.isEmpty) return null;
  // 竖词按所在列从左到右排，线索顺序与格子位置对应（EN-T-515）。
  vertical.sort((a, b) => a.col.compareTo(b.col));
  final top = vertical.map((v) => v.idx).reduce((a, b) => a > b ? a : b);
  return [
    PlacedWord(spine, top, 0, true),
    for (final v in vertical) PlacedWord(v.w, top - v.idx, v.col, false),
  ];
}

class CrosswordRound {
  CrosswordRound(this.placed) {
    if (placed.isEmpty) throw ArgumentError('placed must not be empty');
    for (final p in placed) {
      for (var k = 0; k < p.length; k++) {
        letters[p.cell(k)] = p.word.word[k];
      }
    }
  }

  final List<PlacedWord> placed;
  final Map<(int, int), String> letters = {};
  final Set<(int, int)> filled = {};
  final List<CrossWord> learned = [];
  int _active = 0;

  int get active => _active;
  PlacedWord get current => placed[_active];
  bool isWordDone(int i) => learned.contains(placed[i].word);
  bool get isFinished => learned.length == placed.length;

  /// 字母盘：网格里出现的字母，去重按字母序。
  List<String> get tray => letters.values.toSet().toList()..sort();

  /// 当前词下一个空格；全部拼完则 null。
  (int, int)? get nextCell {
    if (isFinished) return null;
    for (var k = 0; k < current.length; k++) {
      final c = current.cell(k);
      if (!filled.contains(c)) return c;
    }
    return null;
  }

  /// 点中文提示切换到第 [i] 个词（已拼完的忽略）。
  void select(int i) {
    if (i < 0 || i >= placed.length || isWordDone(i)) return;
    _active = i;
  }

  void _advance() {
    for (var i = 0; i < placed.length; i++) {
      if (!isWordDone(i)) {
        _active = i;
        return;
      }
    }
  }

  /// 点字母盘上的字母 [ch]。对了填进下一个空格；错了不扣分。
  CrossMove put(String ch) {
    final c = nextCell;
    if (c == null) return CrossMove.ignored;
    if (letters[c] != ch) return CrossMove.wrong;
    filled.add(c);
    // 交叉格会同时推进另一个词，逐词检查是否拼完。
    var doneNow = false;
    for (final p in placed) {
      if (learned.contains(p.word)) continue;
      var all = true;
      for (var k = 0; k < p.length; k++) {
        if (!filled.contains(p.cell(k))) {
          all = false;
          break;
        }
      }
      if (all) {
        learned.add(p.word);
        doneNow = true;
      }
    }
    if (!doneNow) return CrossMove.accepted;
    if (isFinished) return CrossMove.finished;
    _advance();
    return CrossMove.wordDone;
  }
}

/// 从课词表取可填的词（去重、只含字母、长度 3–8），排不出交叉返回 null。
List<PlacedWord>? crosswordFrom(
  Iterable<({String en, String zh})> source, {
  int offset = 0,
}) {
  final seen = <String>{};
  final out = <CrossWord>[];
  final re = RegExp(r'^[a-z]{3,8}$');
  for (final s in source) {
    final w = s.en.trim().toLowerCase();
    if (!re.hasMatch(w) || !seen.add(w)) continue;
    out.add(CrossWord(word: w, zh: s.zh));
  }
  if (out.length < 2) return null;
  final off = offset % out.length;
  final rotated = [...out.skip(off), ...out.take(off)];
  return layoutCrossword(rotated.take(8).toList());
}
