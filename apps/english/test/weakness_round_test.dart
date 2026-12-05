import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/domain/unit_acceptance.dart';
import 'package:lelexue_english/domain/weakness_round.dart';

Question q(String id, String? kp) => Question(
  id: id,
  prompt: 'p $id',
  options: const ['a', 'b'],
  answer: 0,
  explanation: '',
  knowledgePointId: kp,
);

Unit unitWith(List<Question> qs) => Unit(
  code: 'english.g3.v1.u1',
  title: 'U1',
  scenario: '',
  characters: const [],
  words: const [],
  knowledgePoints: const [],
  levels: [
    Level(
      id: 'l1',
      stage: Stage.word,
      title: 'l1',
      questions: qs,
      passRate: 0.8,
    ),
  ],
  validation: 'passed',
);

void main() {
  final unit = unitWith([
    q('a1', 'k1'),
    q('a2', 'k1'),
    q('a3', 'k1'),
    q('a4', 'k1'),
    q('b1', 'k2'),
    q('b2', 'k2'),
  ]);
  final paper = AcceptancePaper(
    unit: unit.code,
    questions: [q('a1', 'k1'), q('b1', 'k2')],
  );
  const result = AcceptanceResult(
    correct: 0,
    total: 2,
    failedKnowledgePointIds: ['k1', 'k2'],
  );

  test('新题不含验收卷原题，每点最多 2 题', () {
    final r = generateWeaknessRound(unit: unit, paper: paper, result: result);
    expect(r.picks[0].questions.map((e) => e.id), ['a2', 'a3']);
    expect(r.picks[1].questions.map((e) => e.id), ['b2']);
    expect(r.questions.any((e) => e.id == 'a1' || e.id == 'b1'), isFalse);
  });

  test('以往弱点关出过的题不再出现', () {
    final r = generateWeaknessRound(
      unit: unit,
      paper: paper,
      result: result,
      usedQuestionIds: {'a2'},
    );
    expect(r.picks[0].questions.map((e) => e.id), ['a3', 'a4']);
  });

  test('新题不足如实记录，不用原题凑数', () {
    final r = generateWeaknessRound(unit: unit, paper: paper, result: result);
    expect(r.picks[1].shortfall, 1);
    expect(r.shortKnowledgePointIds, ['k2']);
    expect(r.picks[0].shortfall, 0);
  });

  test('没有失分知识点时为空', () {
    final r = generateWeaknessRound(
      unit: unit,
      paper: paper,
      result: const AcceptanceResult(
        correct: 2,
        total: 2,
        failedKnowledgePointIds: [],
      ),
    );
    expect(r.questions, isEmpty);
  });
}
