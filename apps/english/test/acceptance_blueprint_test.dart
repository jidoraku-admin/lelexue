import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/acceptance_blueprint.dart';
import 'package:lelexue_english/domain/combo_dedupe.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/domain/unit_acceptance.dart';

Question q(String id, String kp) => Question(
  id: id,
  prompt: id,
  options: const ['a', 'b'],
  answer: 0,
  explanation: '',
  knowledgePointId: kp,
);

Unit unitOf(List<Question> qs) => Unit(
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
      questions: qs,
      passRate: 0.8,
    ),
  ],
  validation: 'passed',
);

void main() {
  test('按蓝图抽题且避开练习过的题', () {
    final u = unitOf([
      q('a1', 'k1'),
      q('a2', 'k1'),
      q('a3', 'k1'),
      q('b1', 'k2'),
      q('b2', 'k2'),
    ]);
    final p = generateByBlueprint(
      unit: u,
      blueprint: const AcceptanceBlueprint(perKnowledgePoint: {'k1': 2}),
      practicedQuestionIds: {'a1'},
    );
    expect(p.questions.map((x) => x.id), ['a2', 'a3', 'b1']);
  });

  test('可用题不足抛异常', () {
    final u = unitOf([q('a1', 'k1'), q('b1', 'k2')]);
    expect(
      () => generateByBlueprint(
        unit: u,
        blueprint: const AcceptanceBlueprint(),
        practicedQuestionIds: {'a1'},
      ),
      throwsA(isA<AcceptanceException>()),
    );
  });

  test('超过 20 题抛异常', () {
    final u = unitOf([for (var i = 0; i < 21; i++) q('q$i', 'k$i')]);
    expect(
      () => generateByBlueprint(
        unit: u,
        blueprint: const AcceptanceBlueprint(),
        practicedQuestionIds: {},
      ),
      throwsA(isA<AcceptanceException>()),
    );
  });

  test('避开上一份卷子的相同组合', () {
    final u = unitOf([q('a1', 'k1'), q('a2', 'k1'), q('b1', 'k2')]);
    final first = generateByBlueprint(
      unit: u,
      blueprint: const AcceptanceBlueprint(),
      practicedQuestionIds: {},
    );
    final second = generateByBlueprint(
      unit: u,
      blueprint: const AcceptanceBlueprint(),
      practicedQuestionIds: {},
      previousPaperIds: first.questions.map((x) => x.id),
    );
    expect(
      isSameCombo(
        second.questions.map((x) => x.id),
        first.questions.map((x) => x.id),
      ),
      isFalse,
    );
  });
}
