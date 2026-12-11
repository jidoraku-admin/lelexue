import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/mastery/mastery_rules.dart';
import 'package:lelexue_math/mastery/spaced_review.dart';

void main() {
  test('3★ 规则与 mastery-rules/math.json 一致：间隔 3 天、通过 1 次', () {
    expect(mathLevel3Rule.level, 3);
    expect(mathLevel3Rule.reviewGapDays, 3);
    expect(mathLevel3Rule.minPasses, 1);
  });

  test('间隔按 UTC 自然日计算', () {
    final t = DateTime.utc(2026, 12, 1, 23, 59);
    expect(isReviewDue(t, DateTime.utc(2026, 12, 3, 0, 1)), isFalse);
    expect(isReviewDue(t, DateTime.utc(2026, 12, 4, 0, 1)), isTrue);
    expect(isReviewDue(t, DateTime.utc(2026, 12, 9)), isTrue);
  });

  test('复习题优先取未做过的，不足再补做过的', () {
    const c = ['a', 'b', 'c', 'd'];
    expect(pickReviewItems(c, <String>{'a', 'b'}, count: 2), ['c', 'd']);
    expect(pickReviewItems(c, <String>{'a', 'b', 'c'}, count: 2), ['d', 'a']);
    expect(pickReviewItems(c, <String>{}), ['a']);
  });
}
