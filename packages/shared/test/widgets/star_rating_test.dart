import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/settlement_panel.dart';
import 'package:shared/widgets/star_rating.dart';

void main() {
  test('各档边界（total=10）', () {
    expect(starsForAccuracy(10, 10), 3);
    expect(starsForAccuracy(9, 10), 3);
    expect(starsForAccuracy(8, 10), 2);
    expect(starsForAccuracy(6, 10), 2);
    expect(starsForAccuracy(5, 10), 1);
    expect(starsForAccuracy(3, 10), 1);
    expect(starsForAccuracy(2, 10), 0);
    expect(starsForAccuracy(0, 10), 0);
  });
  test('空与越界不保底、不崩', () {
    expect(starsForAccuracy(0, 0), 0);
    expect(starsForAccuracy(5, -1), 0);
    expect(starsForAccuracy(99, 6), 3);
    expect(starsForAccuracy(-3, 6), 0);
  });
  test('结算页与统一函数一致', () {
    for (var t = 0; t <= 12; t++) {
      for (var c = 0; c <= t; c++) {
        expect(settlementStars(c, t), starsForAccuracy(c, t));
      }
    }
  });
}
