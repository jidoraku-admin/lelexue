import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/triple_clear_round.dart';
import 'package:shared/widgets/settlement_panel.dart' show settlementStars, settlementHeadline;

/// EN-T-505：三合一全清后不再 0 星「别灰心」；走弯路多星少，照提示玩仍是满星。
void main() {
  int stars(int total, int misses) => settlementStars(
    tripleClearFirstTry(total: total, misses: misses),
    total,
  );

  test('全清必 ≥1 星，文案不是「别灰心」', () {
    for (final total in [3, 4, 5, 6]) {
      for (final misses in [0, 1, total, total * 3, 99]) {
        final s = stars(total, misses);
        expect(s, greaterThanOrEqualTo(1), reason: '$total 组走了 $misses 次弯路');
        expect(settlementHeadline(s), isNot(contains('别灰心')));
      }
    }
  });

  test('没走弯路是 3 星，走弯路多则星少（乱点不满星）', () {
    expect(stars(3, 0), 3);
    expect(stars(3, 1), lessThan(3));
    expect(stars(3, 50), 1);
  });
}
