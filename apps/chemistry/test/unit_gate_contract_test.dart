import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/question.dart';
import 'package:lelexue_chemistry/content/unit1_question_loader.dart';
import 'package:lelexue_chemistry/content/unit_gate.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:shared/core/core.dart';

// 契约测试（决定 0082 第 9～12 条，H-12）：用假版本数据（单元号从 3 起），
// 证明解锁规则不假设「第一单元 = 1」，只换数据即可换版本、换册。
Question _q(String id, String kp, int level) => Question(
  id: id,
  knowledgePointId: kp,
  level: level,
  prompt: 'p',
  options: const ['a', 'b'],
  answerIndex: 0,
  explanation: 'e',
);

UnitQuestionSet _unit(String kp) => UnitQuestionSet(
  safetyTip: '',
  sets: {
    'X1': [_q('$kp.1', kp, 1)],
  },
);

void main() {
  final scoring = ChemistryScoring(userId: UserId('fake-edition'));
  final gate = ChemistryUnitGate(
    {
      3: _unit('chemistry.g8.v2.u03.k001'),
      4: _unit('chemistry.g8.v2.u04.k001'),
    },
    scoring,
    unlockAll: false,
  );

  test('假版本：数据里的首个单元（3）始终开放', () {
    expect(gate.unitUnlocked(3), isTrue);
  });

  test('假版本：首单元未通关时，后一单元不开放', () {
    expect(gate.unitCleared(3), isFalse);
    expect(gate.unitUnlocked(4), isFalse);
  });
}
