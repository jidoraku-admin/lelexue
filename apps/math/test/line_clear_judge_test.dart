// MA-104 下落方块消行判定：满行即消、放不下标多出、可解性自检。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/line_clear_judge.dart';

void main() {
  test('分数条一行凑满 1 即消', () {
    final b = LineClearBoard(rows: [ClearRow(capacity: 8)]);
    expect(b.place(0, 3).outcome, PlaceOutcome.placed);
    expect(b.place(0, 5).outcome, PlaceOutcome.cleared);
    expect(b.isDone, isTrue);
    expect(b.clearedCount, 1);
  });

  test('凑十：放不下时不改棋盘并给出多出份数', () {
    final b = LineClearBoard(
      rows: [
        ClearRow(capacity: 10, filled: [7]),
      ],
    );
    final r = b.place(0, 5);
    expect(r.outcome, PlaceOutcome.overflow);
    expect(r.over, 2);
    expect(b.rows.single.used, 7);
    expect(b.place(0, 3).outcome, PlaceOutcome.cleared);
  });

  test('行号或份数不对', () {
    final b = LineClearBoard(rows: [ClearRow(capacity: 6)]);
    expect(b.place(1, 2).outcome, PlaceOutcome.invalid);
    expect(b.place(0, 0).outcome, PlaceOutcome.invalid);
  });

  test('可解性自检', () {
    expect(LineClearBoard.solvable([8, 6], [3, 5, 4, 2]), isTrue);
    expect(LineClearBoard.solvable([8], [5, 5]), isFalse);
    expect(LineClearBoard.solvable([5, 5], [4, 6]), isFalse);
    expect(LineClearBoard.solvable([10, 10], [7, 3, 6, 4]), isTrue);
  });
}
