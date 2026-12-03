import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/domain/unit_acceptance.dart';

Question q(String id, String? kp, {int answer = 0}) => Question(
  id: id,
  prompt: 'prompt $id',
  options: const ['a', 'b'],
  answer: answer,
  explanation: '',
  knowledgePointId: kp,
);

Unit unitWith(List<Question> questions) => Unit(
  code: 'english.g3.v1.u1',
  title: 'Unit 1',
  scenario: '',
  characters: const [],
  words: const [],
  knowledgePoints: const [],
  levels: [
    Level(
      id: 'l1',
      stage: Stage.word,
      title: 'l1',
      questions: questions,
      passRate: 0.8,
    ),
  ],
  validation: 'passed',
);

void main() {
  const acceptance = UnitAcceptance();

  final unit = unitWith([
    q('w1', 'k1'),
    q('w2', 'k1'),
    q('s1', 'k2'),
    q('s2', 'k2'),
    q('s3', 'k3'),
    q('nokp', null),
  ]);

  test('知识点按出现顺序去重，忽略未标注题', () {
    expect(acceptance.knowledgePointIds(unit), ['k1', 'k2', 'k3']);
  });

  test('每个知识点取一道题，覆盖全部知识点', () {
    final paper = acceptance.generate(
      unit: unit,
      practicedQuestionIds: const {},
    );
    expect(paper.questions.map((e) => e.knowledgePointId), ['k1', 'k2', 'k3']);
    expect(paper.total, 3);
  });

  test('不与学生做过的题目重复', () {
    final paper = acceptance.generate(
      unit: unit,
      practicedQuestionIds: const {'w1', 's1'},
    );
    expect(paper.questions.map((e) => e.id), ['w2', 's2', 's3']);
  });

  test('某知识点无可用题时拒绝生成不完整的卷子', () {
    expect(
      () => acceptance.generate(unit: unit, practicedQuestionIds: const {'s3'}),
      throwsA(isA<AcceptanceException>()),
    );
  });

  test('分数率 90% 为通过，89% 不通过', () {
    final paper = AcceptancePaper(
      unit: 'u',
      questions: [for (var i = 0; i < 10; i++) q('x$i', 'k$i')],
    );
    final answers = {for (var i = 0; i < 9; i++) 'x$i': 0};
    final pass = acceptance.grade(paper, answers);
    expect(pass.correct, 9);
    expect(pass.passed, isTrue);

    final fail = acceptance.grade(paper, {
      for (var i = 0; i < 8; i++) 'x$i': 0,
    });
    expect(fail.rate, 0.8);
    expect(fail.passed, isFalse);
    expect(fail.failedKnowledgePointIds, ['k8', 'k9']);
  });

  test('未作答计为错误，失分知识点去重', () {
    final paper = AcceptancePaper(
      unit: 'u',
      questions: [q('a', 'k1'), q('b', 'k1', answer: 1), q('c', 'k2')],
    );
    final result = acceptance.grade(paper, {'a': 1, 'b': 0});
    expect(result.correct, 0);
    expect(result.failedKnowledgePointIds, ['k1', 'k2']);
    expect(result.passed, isFalse);
  });

  test('题量超过 20 题时拒绝生成（#25 中事决定）', () {
    final big = unitWith([for (var i = 0; i < 21; i++) q('b$i', 'kp$i')]);
    expect(
      () => acceptance.generate(unit: big, practicedQuestionIds: const {}),
      throwsA(isA<AcceptanceException>()),
    );
  });

  test('每天最多验收 2 次', () {
    expect(acceptance.canAttempt(attemptsToday: 0), isTrue);
    expect(acceptance.canAttempt(attemptsToday: 1), isTrue);
    expect(acceptance.canAttempt(attemptsToday: 2), isFalse);
  });

  test('两次验收之间至少间隔 2 小时', () {
    final last = DateTime(2026, 11, 29, 10);
    expect(
      acceptance.canAttempt(
        attemptsToday: 1,
        lastAttemptAt: last,
        now: last.add(const Duration(hours: 1, minutes: 59)),
      ),
      isFalse,
    );
    expect(
      acceptance.canAttempt(
        attemptsToday: 1,
        lastAttemptAt: last,
        now: last.add(const Duration(hours: 2)),
      ),
      isTrue,
    );
  });

  test('补救：失分知识点的题目按单元顺序列出，每题一次', () {
    const result = AcceptanceResult(
      correct: 0,
      total: 3,
      failedKnowledgePointIds: ['k2', 'k1'],
    );
    final ids = acceptance
        .remediationQuestions(unit, result)
        .map((e) => e.id)
        .toList();
    expect(ids, ['w1', 'w2', 's1', 's2']);
  });

  test('补救未完成时不可再次验收', () {
    expect(
      acceptance.canAttempt(attemptsToday: 1, remediationPending: true),
      isFalse,
    );
    expect(
      acceptance.canAttempt(attemptsToday: 1, remediationPending: false),
      isTrue,
    );
  });

  test('间隔与每日上限同时生效', () {
    final last = DateTime(2026, 11, 29, 10);
    expect(
      acceptance.canAttempt(
        attemptsToday: 2,
        lastAttemptAt: last,
        now: last.add(const Duration(hours: 5)),
      ),
      isFalse,
    );
  });
}
