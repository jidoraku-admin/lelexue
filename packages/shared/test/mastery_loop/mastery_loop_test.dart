import 'package:shared/mastery_loop/mastery_loop.dart';
import 'package:shared/spaced_review/spaced_review.dart';
import 'package:test/test.dart';

void main() {
  groupTests();
  List<String> pool(String kp) => ['$kp.q1', '$kp.q2', '$kp.q3', '$kp.q4'];

  PointAnswer a(String kp, int n, bool ok) =>
      PointAnswer(knowledgePointId: kp, questionId: '$kp.q$n', correct: ok);

  test('答错：回到该点，并给同点后面没做过的另一道题，不是原题', () {
    final run = MasteryRun()..record(a('k1', 1, true));
    final d = run.onWrong(
        knowledgePointId: 'k1', questionId: 'k1.q2', pool: pool);
    expect(d.knowledgePointId, 'k1');
    expect(d.nextQuestionId, 'k1.q3');
    expect(d.poolExhausted, isFalse);
  });

  test('答错：后面没有就回头找没做过的；全做过则不给原题并标池用完', () {
    final run = MasteryRun()
      ..record(a('k1', 1, true))
      ..record(a('k1', 3, true));
    final d = run.onWrong(
        knowledgePointId: 'k1', questionId: 'k1.q4', pool: pool);
    expect(d.nextQuestionId, 'k1.q2');
    run.record(a('k1', 2, true));
    final e = run.onWrong(
        knowledgePointId: 'k1', questionId: 'k1.q4', pool: pool);
    expect(e.nextQuestionId, isNull);
    expect(e.poolExhausted, isTrue);
  });

  test('不同知识点互不影响', () {
    final run = MasteryRun()..record(a('k1', 2, true));
    expect(run.nextUnseen('k2', pool, after: 'k2.q1'), 'k2.q2');
  });

  test('判定：次数不够不算没掌握；达到次数后按 80% 分已掌握与还需再练', () {
    final run = MasteryRun()
      ..record(a('k1', 1, true))
      ..record(a('k1', 2, true))
      ..record(a('k2', 1, true))
      ..record(a('k2', 2, false))
      ..record(a('k2', 3, true))
      ..record(a('k3', 1, true))
      ..record(a('k3', 2, true))
      ..record(a('k3', 3, true))
      ..record(a('k3', 4, true));
    expect(run.resultOf('k1').status, PointStatus.notEnough);
    expect(run.resultOf('k2').status, PointStatus.needsPractice);
    expect(run.resultOf('k3').status, PointStatus.mastered);
    final s = run.summary(['k1', 'k2', 'k3', 'k4']);
    expect(s.masteredIds, ['k3']);
    expect(s.needPracticeIds, ['k1', 'k2', 'k4']);
    expect(s.allMastered, isFalse);
  });

  test('课末：已掌握的点登记隔天复习，已有记录不重置，没掌握的不登记', () {
    final run = MasteryRun()
      ..record(a('k3', 1, true))
      ..record(a('k3', 2, true))
      ..record(a('k3', 3, true))
      ..record(a('k2', 1, false));
    final sch = DefaultSpacedReviewScheduler();
    final old = ReviewSchedule(
        knowledgePointId: 'k3', dueDay: DateTime(2026, 12, 20), intervalIndex: 2);
    final out = run.summary(['k2', 'k3']).reviewsToRegister(
        scheduler: sch,
        existing: {'k3': old},
        today: DateTime(2026, 12, 30));
    expect(out.keys, ['k3']);
    expect(out['k3']!.dueDay, DateTime(2026, 12, 20));
    final fresh = MasteryRun()
      ..record(a('k5', 1, true))
      ..record(a('k5', 2, true))
      ..record(a('k5', 3, true));
    final out2 = fresh.summary(['k5']).reviewsToRegister(
        scheduler: sch, existing: {}, today: DateTime(2026, 12, 30));
    expect(out2['k5']!.dueDay, DateTime(2026, 12, 31));
  });

  test('再来一组：只出没掌握的点，每点取没做过的题，至多 perPoint 道', () {
    final run = MasteryRun()
      ..record(a('k2', 1, false))
      ..record(a('k2', 2, false))
      ..record(a('k2', 3, true))
      ..record(a('k3', 1, true))
      ..record(a('k3', 2, true))
      ..record(a('k3', 3, true));
    final g = run.nextGroup(lessonPoints: ['k2', 'k3'], pool: pool);
    expect(g.keys, ['k2']);
    expect(g['k2'], ['k2.q4']);
  });

  test('结算条目：文案不含编号，没掌握写还需再练', () {
    final run = MasteryRun()
      ..record(a('k2', 1, false))
      ..record(a('k2', 2, false))
      ..record(a('k2', 3, true));
    final items = run
        .summary(['k2'])
        .toLearnedItems((id) => id == 'k2' ? '同分母分数比大小' : id);
    expect(items.single.title, '同分母分数比大小');
    expect(items.single.explanation, '答对 1/3，还需再练');
  });
}

void groupTests() {
  group('并组与了解类', () {
    PointAnswer a(String kp, String q, bool ok) =>
        PointAnswer(knowledgePointId: kp, questionId: q, correct: ok);

    test('组内合计不足 5 次不判断，够 5 次且首答正确率 ≥80% 整组掌握', () {
      final run = MasteryRun(groups: {'g1': ['k1', 'k2', 'k3']});
      for (var i = 0; i < 4; i++) {
        run.record(a('k${i % 3 + 1}', 'q$i', true));
      }
      expect(run.summary(['k1', 'k2', 'k3']).points.single.status, PointStatus.notEnough);
      run.record(a('k1', 'q9', true));
      final s = run.summary(['k1', 'k2', 'k3']);
      expect(s.points.length, 1);
      expect(s.points.single.status, PointStatus.mastered);
      expect(s.masteredIds, ['k1', 'k2', 'k3']);
    });

    test('首答错多了还需再练；答错后重做同题不改首答', () {
      final run = MasteryRun(groups: {'g1': ['k1', 'k2']});
      for (var i = 0; i < 5; i++) {
        run.record(a('k1', 'q$i', i < 3));
      }
      run.record(a('k2', 'q5', true));
      run.record(a('k1', 'q3', true)); // 重做，不改首答
      final r = run.summary(['k1', 'k2']).points.single;
      expect(r.status, PointStatus.needsPractice);
      expect(run.summary(['k1', 'k2']).needPracticeIds, ['k1', 'k2']);
    });

    test('历史作答带进来，5 次可分布在首轮、闯关和复习里', () {
      final run = MasteryRun(
        groups: {'g1': ['k1', 'k2']},
        history: [a('k1', 'q0', true), a('k2', 'q1', true), a('k1', 'q2', true)],
      );
      run.record(a('k2', 'q3', true));
      run.record(a('k1', 'q4', true));
      expect(run.summary(['k1']).points.single.status, PointStatus.mastered);
    });

    test('组内有点一次都没答过，合计够了也不算整组掌握', () {
      final run = MasteryRun(groups: {'g1': ['k1', 'k2']});
      for (var i = 0; i < 5; i++) {
        run.record(a('k1', 'q$i', true));
      }
      expect(run.resultOf('g1').status, PointStatus.notEnough);
      run.record(a('k2', 'q9', true));
      expect(run.resultOf('g1').status, PointStatus.mastered);
    });

    test('从分层分组数据读：了解类、组、组名', () {
      final t = MasteryTiers.fromJson({
        'aware': ['c1'],
        'groups': {
          'g01': {'name': '氧气的性质', 'members': ['k1', 'k2']}
        }
      });
      final run = MasteryRun.withTiers(t);
      expect(run.resultOf('c1').status, PointStatus.notEnough);
      expect(t.nameOf((id) => '点$id')('g01'), '氧气的性质');
      expect(t.nameOf((id) => '点$id')('k9'), '点k9');
    });

    test('了解类点：问到一次即算，没问到不算', () {
      final run = MasteryRun(awareness: {'c1'});
      expect(run.resultOf('c1').status, PointStatus.notEnough);
      run.record(a('c1', 'q1', false));
      expect(run.resultOf('c1').status, PointStatus.mastered);
    });
  });
}
