import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/readings.dart';

import 'support/ch01_fixture.dart';

import 'package:lelexue_physics/mastery/mastery_rules.dart';

void main() {
  group('刻度尺读数判定', () {
    test('正确读数在容差内通过', () {
      expect(isCorrectRulerLength(2.45, 2.45), isTrue);
      expect(isCorrectRulerLength(2.46, 2.45), isTrue);
      expect(isCorrectRulerLength(2.47, 2.45), isTrue);
      expect(isCorrectRulerLength(2.48, 2.45), isFalse);
    });
  });

  group('题目判定', () {
    test('每道题的标准答案能通过判定', () {
      for (final q in firstSliceQuestions) {
        expect(q, isA<RulerQuestion>());
        expect(
          judgeQuestion(q, answerCm: (q as RulerQuestion).trueLengthCm),
          isTrue,
        );
      }
    });
    test('题目共 5 道', () {
      expect(firstSliceQuestions.length, 5);
    });
  });

  group('规则声明', () {
    test('1★ 已声明且不发放经验，2★ 发放经验', () {
      final l1 = physicsMasteryRules.firstWhere((r) => r.level == 1);
      final l2 = physicsMasteryRules.firstWhere((r) => r.level == 2);
      expect(l1.grantsExperience, isFalse);
      expect(l2.grantsExperience, isTrue);
      expect(l1.minAccuracy, 0.8);
      expect(l1.minAttempts, 5);
    });
  });
}
