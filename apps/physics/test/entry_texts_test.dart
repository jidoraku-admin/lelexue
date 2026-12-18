import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/entry_texts.dart';

// PH-IN-24：入口页读取失败提示在数据里，不在 Dart 里。
void main() {
  final src = File('assets/pep/g8a/data/entry-ui.json').readAsStringSync();

  test('entry-ui.json 含全部文案键', () {
    final t = parseEntryTexts(src);
    for (final k in entryTextKeys) {
      expect(t[k], isNotEmpty, reason: k);
    }
  });

  test('缺键或格式错误抛 FormatException', () {
    expect(() => parseEntryTexts('{"texts":{}}'), throwsFormatException);
    expect(() => parseEntryTexts('not json'), throwsFormatException);
  });
}
