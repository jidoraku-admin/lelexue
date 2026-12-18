import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/lamp/lamp_texts.dart';

import 'support/lamp_texts_fixture.dart';

void main() {
  test('灯灯文案含全部键且非空', () {
    for (final k in lampTextKeys) {
      expect(testLampTexts[k], isNotEmpty, reason: k);
    }
  });

  test('占位符替换', () {
    final s = testLampTexts.fill('bubbleClose', {'bubble': 'X'});
    expect(s, contains('X'));
    expect(s, isNot(contains('{')));
  });

  test('缺键或格式错误抛 FormatException', () {
    expect(() => parseLampTexts('{"texts":{}}'), throwsFormatException);
    expect(() => parseLampTexts('x'), throwsFormatException);
  });
}
