import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';

// PH-IN-24：学习关与知识卡册界面文案在数据里，不在 Dart 里。
void main() {
  final src = File('assets/pep/g8a/learn/ui.json').readAsStringSync();

  test('ui.json 含全部文案键，占位符可替换干净', () {
    final t = parseLearnTexts(src);
    for (final k in learnTextKeys) {
      expect(t[k], isNotEmpty, reason: k);
    }
    final p = t.fill('progress', {'n': 2, 'total': 5});
    expect(p, contains('2'));
    expect(p, contains('5'));
    expect(p.contains('{'), isFalse);
    expect(t.fill('lessonTitle', {'title': 'X'}).contains('{'), isFalse);
  });

  test('缺键或格式错误抛 FormatException', () {
    expect(() => parseLearnTexts('{'), throwsFormatException);
    expect(() => parseLearnTexts('{"texts":{}}'), throwsFormatException);
    expect(() => parseLearnTexts('[]'), throwsFormatException);
  });
}
