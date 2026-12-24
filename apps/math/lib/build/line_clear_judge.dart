// MA-104 下落方块消行玩法的判定模型（逻辑层，画面稍后接）。
// 设计见 docs/planning/round2-gameplay-refs-2026-12-24.md：分数条每行凑满「1」即消、凑十消行；
// 学生自己选放哪一行，不自动下落、不加速、不计时。

/// 一行：容量 [capacity] 份（分数条 = 分母；凑十 = 10），已放的块按份数累加。
class ClearRow {
  ClearRow({required this.capacity, List<int> filled = const []})
    : filled = List.of(filled);
  final int capacity;
  final List<int> filled;

  int get used => filled.fold(0, (a, b) => a + b);
  int get left => capacity - used;
  bool get isFull => used == capacity;
}

enum PlaceOutcome {
  /// 放进去了，还没满。
  placed,

  /// 放进去后这一行刚好满，已消除。
  cleared,

  /// 放不下：份数超出这一行剩下的空位，棋盘不变，[PlaceResult.over] 给出多出的份数。
  overflow,

  /// 行号不对或块份数不是正整数。
  invalid,
}

class PlaceResult {
  const PlaceResult(this.outcome, {this.over = 0});
  final PlaceOutcome outcome;

  /// overflow 时多出的份数（画面上标「多了」）。
  final int over;
}

class LineClearBoard {
  LineClearBoard({required List<ClearRow> rows}) : rows = List.of(rows);
  final List<ClearRow> rows;
  int clearedCount = 0;

  /// 所有行都已消除。
  bool get isDone => rows.isEmpty;

  /// 把一块（[value] 份）放进第 [rowIndex] 行。
  PlaceResult place(int rowIndex, int value) {
    if (rowIndex < 0 || rowIndex >= rows.length || value <= 0) {
      return const PlaceResult(PlaceOutcome.invalid);
    }
    final row = rows[rowIndex];
    if (value > row.left) {
      return PlaceResult(PlaceOutcome.overflow, over: value - row.left);
    }
    row.filled.add(value);
    if (row.isFull) {
      rows.removeAt(rowIndex);
      clearedCount++;
      return const PlaceResult(PlaceOutcome.cleared);
    }
    return const PlaceResult(PlaceOutcome.placed);
  }

  /// 出题自检：这一组块能否把各行剩下的空位恰好凑满。
  static bool solvable(List<int> capacitiesLeft, List<int> pieces) {
    if (capacitiesLeft.fold(0, (a, b) => a + b) !=
        pieces.fold(0, (a, b) => a + b)) {
      return false;
    }
    final ps = List.of(pieces)..sort((a, b) => b.compareTo(a));
    bool go(int i, List<int> caps) {
      if (i == ps.length) return caps.every((c) => c == 0);
      final seen = <int>{};
      for (var r = 0; r < caps.length; r++) {
        if (caps[r] < ps[i] || !seen.add(caps[r])) continue;
        caps[r] -= ps[i];
        final ok = go(i + 1, caps);
        caps[r] += ps[i];
        if (ok) return true;
      }
      return false;
    }

    return go(0, List.of(capacitiesLeft));
  }
}
