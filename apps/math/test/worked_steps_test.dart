import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/worked_steps.dart';

void main() {
  test('先乘除后加减，逐步写出', () {
    expect(workedSteps('9 + 4 × 6 = ？', '33'), '9 + 4 × 6 = 9 + 24 = 33');
  });
  test('括号先算；同级从左到右', () {
    expect(workedSteps('(8 + 2) × 3', '30'), '(8 + 2) × 3 = 10 × 3 = 30');
    expect(workedSteps('算一算：72 ÷ 8 × 3 = ？', '27'), '72 ÷ 8 × 3 = 9 × 3 = 27');
  });
  test('结果与标准答案不符、或不是算式时不写', () {
    expect(workedSteps('9 + 4 × 6', '40'), isNull);
    expect(workedSteps('小明有 50 元，买了文具', '20'), isNull);
  });
}
