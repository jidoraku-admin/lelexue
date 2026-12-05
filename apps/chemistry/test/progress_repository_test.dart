import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/scoring/progress_repository.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

// C1-10-b：学科进度按 UserId 键读写（0031 第 1 条，progress-store.md）。
const kp = 'chemistry.g9.v1.u01.k001';
final t0 = DateTime.utc(2026, 12, 1, 8);

ChemistryScoring _scoring(UserId u, [void Function()? onChanged]) =>
    ChemistryScoring(
      userId: u,
      reviewInterval: const Duration(hours: 24),
      onChanged: onChanged,
    );

void _master2(ChemistryScoring s) {
  for (var i = 0; i < 5; i++) {
    s.recordAnswer(
      knowledgePointId: kp,
      level: 2,
      correct: true,
      answeredAt: t0,
      questionId: 'q$i',
    );
  }
}

ProgressKey _key(UserId u) =>
    ProgressKey(subject: SubjectCode.chemistry, userId: u, scope: 'progress');

void main() {
  test('保存后在新对象上恢复，掌握状态、2★ 时间、题目 id 一致', () async {
    final storage = InMemoryProgressStorage();
    final u = UserId('u-1');
    final repo = ChemistryProgressRepository(storage: storage, userId: u);
    final a = _scoring(u);
    _master2(a);
    await repo.save(a);

    final b = _scoring(u);
    expect(await repo.load(b), isTrue);
    expect(b.isMastered(kp, 2), isTrue);
    expect(b.twoStarAchievedAt(kp), t0);
    expect(b.twoStarQuestionIds(kp), {'q0', 'q1', 'q2', 'q3', 'q4'});
    // 恢复后不会重复产生掌握草稿（经验只给一次）。
    expect(b.drainPendingMastery(), isEmpty);
    expect(
      b.recordAnswer(
        knowledgePointId: kp,
        level: 2,
        correct: true,
        answeredAt: t0,
      ),
      isFalse,
    );
  });

  test('不同 UserId 互不可见，键为 chemistry.<userId>.progress', () async {
    final storage = InMemoryProgressStorage();
    final a = ChemistryProgressRepository(
      storage: storage,
      userId: UserId('u-a'),
    );
    final b = ChemistryProgressRepository(
      storage: storage,
      userId: UserId('u-b'),
    );
    final sa = _scoring(UserId('u-a'));
    _master2(sa);
    await a.save(sa);

    final sb = _scoring(UserId('u-b'));
    expect(await b.load(sb), isFalse);
    expect(sb.isMastered(kp, 2), isFalse);
    expect(_key(UserId('u-a')).value, 'chemistry.u-a.progress');
    expect(await storage.read(_key(UserId('u-a'))), isNotNull);
    expect(await storage.read(_key(UserId('u-b'))), isNull);
  });

  test('损坏内容按空进度处理，load 不覆盖原值', () async {
    final storage = InMemoryProgressStorage();
    final u = UserId('u-bad');
    await storage.write(_key(u), '{not json');
    final repo = ChemistryProgressRepository(storage: storage, userId: u);
    final s = _scoring(u);
    expect(await repo.load(s), isFalse);
    expect(await storage.read(_key(u)), '{not json');
    expect(s.isMastered(kp, 2), isFalse);

    // 结构合法但知识点 id 不合法：整体拒绝，状态不变。
    await storage.write(
      _key(u),
      '{"version":1,"tallies":[{"kp":"bad","level":1,"attempts":1,"correct":1}],'
      '"mastered":[],"twoStarAt":{},"reviewPassed":[],"level2QuestionIds":{}}',
    );
    expect(await repo.load(s), isFalse);
    expect(s.isMastered(kp, 2), isFalse);
  });

  test('作答后通过 onChanged 自动保存', () async {
    final storage = InMemoryProgressStorage();
    final u = UserId('u-auto');
    final repo = ChemistryProgressRepository(storage: storage, userId: u);
    late final ChemistryScoring s;
    s = _scoring(u, () => repo.save(s));
    _master2(s);
    await Future<void>.delayed(Duration.zero);
    final loaded = _scoring(u);
    expect(await repo.load(loaded), isTrue);
    expect(loaded.isMastered(kp, 2), isTrue);
  });

  test('间隔复习通过状态与 3★ 作答计数可恢复', () async {
    final storage = InMemoryProgressStorage();
    final u = UserId('u-3');
    final repo = ChemistryProgressRepository(storage: storage, userId: u);
    final a = _scoring(u);
    _master2(a);
    final later = t0.add(const Duration(hours: 25));
    a.recordReview(knowledgePointId: kp, correct: true, answeredAt: later);
    for (var i = 0; i < 4; i++) {
      a.recordAnswer(
        knowledgePointId: kp,
        level: 3,
        correct: true,
        answeredAt: later,
        newContext: true,
      );
    }
    await repo.save(a);

    final b = _scoring(u);
    await repo.load(b);
    expect(b.isReviewPassed(kp), isTrue);
    expect(
      b.recordAnswer(
        knowledgePointId: kp,
        level: 3,
        correct: true,
        answeredAt: later,
        newContext: true,
      ),
      isTrue,
    );
  });
}
