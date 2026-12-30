// MA-303：闯里 1～2 题的小关不按比例给星：过了就算过，不出现 0 星。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/math_settlement.dart';

void main() {
  test('1～2 题小关：一次过 3 星，错过再做对 2 星，都算过', () {
    expect(mathDareStars(1, 1), 3);
    expect(mathDareStars(0, 1), 2);
    expect(mathDareStars(2, 2), 3);
    expect(mathDareStars(1, 2), 2);
    expect(mathDareStars(0, 2), 2);
    for (final t in [1, 2]) {
      for (var c = 0; c <= t; c++) {
        expect(mathDarePassed(c, t), isTrue);
      }
    }
  });

  test('3 题及以上沿用全站口径，0 星不算过', () {
    expect(mathDarePassed(0, 5), isFalse);
    expect(mathDarePassed(5, 5), isTrue);
    expect(mathDareStars(5, 5), 3);
    expect(mathDarePassed(0, 0), isFalse);
  });
}
