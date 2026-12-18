import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/hub_texts.dart';

void main() {
  final raw = File('assets/pep/g8a/data/hub-ui.json').readAsStringSync();

  test('入口页文案：键齐全，占位符可替换', () {
    final t = parseHubTexts(raw);
    for (final k in hubTextKeys) {
      expect(t[k], isNotEmpty);
    }
    expect(t.fill('level', {'level': 3}), '探索员等级 3');
    expect(t.fill('bossPassed', {'name': 'A', 'next': 'B'}), 'A Boss 通过，B已开放！');
  });

  test('缺键或格式错误抛 FormatException', () {
    expect(() => parseHubTexts('{"texts":{}}'), throwsFormatException);
    expect(() => parseHubTexts('not json'), throwsFormatException);
    expect(() => parseHubTexts('{}'), throwsFormatException);
  });
}
