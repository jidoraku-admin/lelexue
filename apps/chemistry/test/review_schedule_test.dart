import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/question.dart';
import 'package:lelexue_chemistry/scoring/review_schedule.dart';

const _kp = 'chemistry.g9.v1.u02.k001';
const _other = 'chemistry.g9.v1.u02.k002';
const _interval = Duration(days: 3);

final _twoStarAt = DateTime.utc(2026, 12, 1, 8);

Question _q(String id, String kp) => Question(
  id: id,
  knowledgePointId: kp,
  level: 2,
  prompt: '题目 $id',
  options: const ['甲', '乙'],
  answerIndex: 0,
  explanation: '解释',
);

void main() {
  group('未配置间隔（null）时 3★ 不启用', () {
    test('没有到期时间', () {
      expect(reviewDueAt(twoStarAt: _twoStarAt, interval: null), isNull);
    });

    test('任何时间都不到期，即使已过很久', () {
      expect(
        isReviewDue(
          twoStarAt: _twoStarAt,
          interval: null,
          now: _twoStarAt.add(const Duration(days: 365)),
        ),
        isFalse,
      );
    });

    test('不返回复习题', () {
      final pool = [_q('a', _kp), _q('b', _kp)];
      expect(
        nextReviewQuestion(
          pool: pool,
          knowledgePointId: _kp,
          twoStarQuestionId: 'a',
          twoStarAt: _twoStarAt,
          interval: null,
          now: _twoStarAt.add(const Duration(days: 365)),
        ),
        isNull,
      );
    });
  });

  group('配置间隔后的到期判断', () {
    test('到期时间 = 2★ 达到时间 + 间隔（UTC）', () {
      expect(
        reviewDueAt(twoStarAt: _twoStarAt, interval: _interval),
        DateTime.utc(2026, 12, 4, 8),
      );
    });

    test('未满间隔不到期', () {
      expect(
        isReviewDue(
          twoStarAt: _twoStarAt,
          interval: _interval,
          now: _twoStarAt
              .add(const Duration(days: 3))
              .subtract(const Duration(seconds: 1)),
        ),
        isFalse,
      );
    });

    test('恰好满间隔即到期，与 ChemistryScoring.recordReview 的边界一致', () {
      expect(
        isReviewDue(
          twoStarAt: _twoStarAt,
          interval: _interval,
          now: _twoStarAt.add(_interval),
        ),
        isTrue,
      );
    });

    test('比较统一按 UTC，本地时区不影响结果', () {
      final localNow = _twoStarAt.add(_interval).toLocal();
      expect(
        isReviewDue(twoStarAt: _twoStarAt, interval: _interval, now: localNow),
        isTrue,
      );
    });
  });

  group('到期后选题', () {
    test('到期时返回同一知识点、id 不同于 2★ 的复习题', () {
      final pool = [_q('a', _kp), _q('b', _kp), _q('c', _other)];
      final picked = nextReviewQuestion(
        pool: pool,
        knowledgePointId: _kp,
        twoStarQuestionId: 'a',
        twoStarAt: _twoStarAt,
        interval: _interval,
        now: _twoStarAt.add(_interval),
      );
      expect(picked?.id, 'b');
    });

    test('未到期时不返回复习题', () {
      final pool = [_q('a', _kp), _q('b', _kp)];
      expect(
        nextReviewQuestion(
          pool: pool,
          knowledgePointId: _kp,
          twoStarQuestionId: 'a',
          twoStarAt: _twoStarAt,
          interval: _interval,
          now: _twoStarAt.add(const Duration(days: 1)),
        ),
        isNull,
      );
    });

    test('题库没有第二道题时返回 null，不临时复用 2★ 原题', () {
      final pool = [_q('a', _kp)];
      expect(
        nextReviewQuestion(
          pool: pool,
          knowledgePointId: _kp,
          twoStarQuestionId: 'a',
          twoStarAt: _twoStarAt,
          interval: _interval,
          now: _twoStarAt.add(const Duration(days: 30)),
        ),
        isNull,
      );
    });
  });
}
