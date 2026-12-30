import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/question.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/scoring/review_schedule.dart';
import 'package:shared/core/core.dart';

import 'unit1_fixture.dart';

// C1-06-g 验收自检：3★ 与间隔复习的端到端路径（第一单元，纳入 C1-09）。
const _kp = 'chemistry.g9.v1.u01.k001';
const _interval = Duration(days: 1);
final _t0 = DateTime.utc(2026, 12, 1, 8);

ChemistryScoring _withTwoStar() {
  final s = ChemistryScoring(
    userId: UserId('acc-user'),
    reviewInterval: _interval,
  );
  for (var i = 1; i <= 5; i++) {
    s.recordAnswer(
      knowledgePointId: _kp,
      level: 2,
      correct: true,
      answeredAt: _t0,
      questionId: 'q$i',
    );
  }
  return s;
}

void _answerLevel3(ChemistryScoring s, {int count = 5}) {
  for (var i = 0; i < count; i++) {
    s.recordAnswer(
      knowledgePointId: _kp,
      level: 3,
      correct: true,
      answeredAt: _t0.add(const Duration(days: 1)),
      newContext: true,
    );
  }
}

void main() {
  test('验收：2★ 达到后复习到期前不计，到期答对且 3★ 新语境达标才点亮 3★', () {
    final s = _withTwoStar();
    expect(s.isMastered(_kp, 2), isTrue);
    _answerLevel3(s);
    expect(s.isMastered(_kp, 3), isFalse);
    s.recordReview(
      knowledgePointId: _kp,
      correct: true,
      answeredAt: _t0.add(const Duration(hours: 1)),
    );
    expect(s.isReviewPassed(_kp), isFalse);
    s.recordReview(
      knowledgePointId: _kp,
      correct: false,
      answeredAt: _t0.add(_interval),
    );
    expect(s.isReviewPassed(_kp), isFalse);
    final first = s.recordReview(
      knowledgePointId: _kp,
      correct: true,
      answeredAt: _t0.add(_interval),
    );
    expect(first, isTrue);
    expect(s.isMastered(_kp, 3), isTrue);
    final drafts = s.drainPendingMastery().where((d) => d.level == 3).toList();
    expect(drafts.length, 1);
    expect(
      s.recordReview(
        knowledgePointId: _kp,
        correct: true,
        answeredAt: _t0.add(_interval),
      ),
      isFalse,
    );
    expect(s.drainPendingMastery(), isEmpty);
  });

  test('验收：3★ 只接受新语境作答，旧语境（未标记）抛错', () {
    final s = _withTwoStar();
    expect(
      () => s.recordAnswer(
        knowledgePointId: _kp,
        level: 3,
        correct: true,
        answeredAt: _t0.add(_interval),
      ),
      throwsArgumentError,
    );
  });

  test('验收：未配置间隔时 3★ 与复习整体关闭', () {
    final s = ChemistryScoring(userId: UserId('acc-user'));
    expect(
      s.recordAnswer(
        knowledgePointId: _kp,
        level: 3,
        correct: true,
        answeredAt: _t0,
        newContext: true,
      ),
      isFalse,
    );
    expect(
      isReviewDue(
        twoStarAt: _t0,
        interval: null,
        now: _t0.add(const Duration(days: 999)),
      ),
      isFalse,
    );
  });

  test('验收：复习题取自题库中与 2★ 已答题不同的题', () {
    final fx = loadUnit1Fixture();
    final all = [...fx.of(unit1SetU1aL2), ...fx.of(unit1SetU1bL2)];
    // 细分编码后（C-IN-316）取题最多的那个知识点来验。
    final byKp = <String, List<Question>>{};
    for (final q in all) {
      byKp.putIfAbsent(q.knowledgePointId, () => []).add(q);
    }
    final kp = byKp.entries
        .reduce((a, b) => a.value.length >= b.value.length ? a : b)
        .key;
    final pool = byKp[kp]!;
    expect(pool.length, greaterThan(1));
    final used = pool.first;
    final q = nextReviewQuestion(
      pool: pool,
      knowledgePointId: kp,
      twoStarQuestionId: used.id,
      twoStarAt: _t0,
      interval: _interval,
      now: _t0.add(_interval),
    );
    expect(q, isNotNull);
    expect(q!.id, isNot(used.id));
    expect(
      nextReviewQuestion(
        pool: pool,
        knowledgePointId: kp,
        twoStarQuestionId: used.id,
        twoStarAt: _t0,
        interval: _interval,
        now: _t0.add(const Duration(hours: 1)),
      ),
      isNull,
    );
  });
}
