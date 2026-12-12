import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/hint_rule.dart';

void main() {
  test('未用提示答对按本应星级计', () {
    for (final s in [1, 2, 3]) {
      expect(starForAnswer(correct: true, hintUsed: false, earnedStar: s), s);
    }
  });
  test('用提示答对最多计 1★', () {
    for (final s in [1, 2, 3]) {
      expect(starForAnswer(correct: true, hintUsed: true, earnedStar: s), 1);
    }
  });
  test('答错不计星，无论是否用提示', () {
    expect(starForAnswer(correct: false, hintUsed: false, earnedStar: 2), 0);
    expect(starForAnswer(correct: false, hintUsed: true, earnedStar: 3), 0);
  });
  test('越界星级被收敛到 1–3', () {
    expect(starForAnswer(correct: true, hintUsed: false, earnedStar: 9), 3);
    expect(starForAnswer(correct: true, hintUsed: false, earnedStar: 0), 1);
  });
  test('用提示的题不计入 2★、3★ 判定', () {
    expect(
      countsTowardStar(correct: true, hintUsed: true, targetStar: 2),
      false,
    );
    expect(
      countsTowardStar(correct: true, hintUsed: true, targetStar: 3),
      false,
    );
    expect(
      countsTowardStar(correct: true, hintUsed: false, targetStar: 2),
      true,
    );
    expect(
      countsTowardStar(correct: true, hintUsed: false, targetStar: 3),
      true,
    );
    expect(
      countsTowardStar(correct: false, hintUsed: false, targetStar: 2),
      false,
    );
  });
}
