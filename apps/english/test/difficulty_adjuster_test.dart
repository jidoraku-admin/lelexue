import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/difficulty_adjuster.dart';

DifficultyState run(DifficultyState s, List<bool> answers) {
  for (final a in answers) {
    s = adjustDifficulty(s, correct: a).state;
  }
  return s;
}

void main() {
  test('连对 3 题上调一级并清零', () {
    final s = run(const DifficultyState(difficulty: 2), [true, true, true]);
    expect(s.difficulty, 3);
    expect(s.correctStreak, 0);
  });
  test('连对 2 题不升', () {
    expect(
      run(const DifficultyState(difficulty: 2), [true, true]).difficulty,
      2,
    );
  });
  test('连错 2 题下调一级并附加讲解', () {
    var o = adjustDifficulty(
      const DifficultyState(difficulty: 3),
      correct: false,
    );
    expect(o.explain, false);
    o = adjustDifficulty(o.state, correct: false);
    expect(o.state.difficulty, 2);
    expect(o.explain, true);
  });
  test('答错后答对会打断连错，不降级', () {
    expect(
      run(const DifficultyState(difficulty: 3), [
        false,
        true,
        false,
      ]).difficulty,
      3,
    );
  });
  test('答错打断连对计数', () {
    expect(
      run(const DifficultyState(difficulty: 2), [
        true,
        true,
        false,
        true,
      ]).difficulty,
      2,
    );
  });
  test('上下限不越界', () {
    expect(
      run(const DifficultyState(difficulty: 5), [true, true, true]).difficulty,
      5,
    );
    final o = adjustDifficulty(
      const DifficultyState(difficulty: 1, wrongStreak: 1),
      correct: false,
    );
    expect(o.state.difficulty, 1);
    expect(o.explain, true);
  });
}
