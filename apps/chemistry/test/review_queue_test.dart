import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/question.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/scoring/review_queue.dart';
import 'package:shared/core/core.dart';

const _kp = 'chemistry.g9.v1.u01.k001';
const _interval = Duration(days: 1);
final _t0 = DateTime.utc(2026, 12, 1, 8);

Question _q(String id, int level, {String kp = _kp}) => Question(
  id: id,
  knowledgePointId: kp,
  level: level,
  prompt: '题目 $id',
  options: const ['甲', '乙'],
  answerIndex: 0,
  explanation: '解释',
);

/// 用 5 道 2★ 题（q1 至 q5）全部答对，使 2★ 在 [_t0] 达到。
ChemistryScoring _scoringWithTwoStar({Duration? interval = _interval}) {
  final scoring = ChemistryScoring(
    userId: UserId('test-user'),
    reviewInterval: interval,
  );
  for (var i = 1; i <= 5; i++) {
    scoring.recordAnswer(
      knowledgePointId: _kp,
      level: 2,
      correct: true,
      answeredAt: _t0,
      questionId: 'q$i',
    );
  }
  return scoring;
}

final _pool = [for (var i = 1; i <= 5; i++) _q('q$i', 2), _q('r1', 2)];

void main() {
  group('间隔未配置（null）', () {
    test('没有到期复习题', () {
      final scoring = _scoringWithTwoStar(interval: null);
      expect(
        dueReviewQuestions(
          scoring: scoring,
          pool: _pool,
          now: _t0.add(const Duration(days: 365)),
        ),
        isEmpty,
      );
    });
  });

  group('间隔已配置', () {
    test('间隔未到不出题', () {
      final scoring = _scoringWithTwoStar();
      expect(
        dueReviewQuestions(
          scoring: scoring,
          pool: _pool,
          now: _t0.add(const Duration(hours: 23)),
        ),
        isEmpty,
      );
    });

    test('到期后只出 2★ 未用过的题', () {
      final scoring = _scoringWithTwoStar();
      final due = dueReviewQuestions(
        scoring: scoring,
        pool: _pool,
        now: _t0.add(_interval),
      );
      expect(due.map((q) => q.id), ['r1']);
    });

    test('2★ 题目 id 未记录时不出题（无法保证复习题不同）', () {
      final scoring = ChemistryScoring(
        userId: UserId('test-user'),
        reviewInterval: _interval,
      );
      for (var i = 1; i <= 5; i++) {
        scoring.recordAnswer(
          knowledgePointId: _kp,
          level: 2,
          correct: true,
          answeredAt: _t0,
        );
      }
      expect(
        dueReviewQuestions(
          scoring: scoring,
          pool: _pool,
          now: _t0.add(_interval),
        ),
        isEmpty,
      );
    });

    test('通过复习后不再出题', () {
      final scoring = _scoringWithTwoStar();
      final later = _t0.add(_interval);
      scoring.recordReview(
        knowledgePointId: _kp,
        correct: true,
        answeredAt: later,
      );
      expect(scoring.isReviewPassed(_kp), isTrue);
      expect(
        dueReviewQuestions(scoring: scoring, pool: _pool, now: later),
        isEmpty,
      );
    });

    test('答错后仍然到期，可再次出题', () {
      final scoring = _scoringWithTwoStar();
      final later = _t0.add(_interval);
      expect(
        scoring.recordReview(
          knowledgePointId: _kp,
          correct: false,
          answeredAt: later,
        ),
        isFalse,
      );
      expect(scoring.isReviewPassed(_kp), isFalse);
      expect(
        dueReviewQuestions(
          scoring: scoring,
          pool: _pool,
          now: later,
        ).map((q) => q.id),
        ['r1'],
      );
    });

    test('没有 2★ 达到的知识点不出题', () {
      final scoring = ChemistryScoring(
        userId: UserId('test-user'),
        reviewInterval: _interval,
      );
      expect(
        dueReviewQuestions(
          scoring: scoring,
          pool: _pool,
          now: _t0.add(const Duration(days: 9)),
        ),
        isEmpty,
      );
    });
  });
}
