import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/review/review_texts.dart';

// PH-IN-24：复习界面文案在数据里，不在 Dart 里。
void main() {
  final src = File('assets/pep/g8a/data/review-ui.json').readAsStringSync();

  test('review-ui.json 含全部文案键，占位符可替换干净', () {
    final t = parseReviewTexts(src);
    for (final k in reviewTextKeys) {
      expect(t[k], isNotEmpty, reason: k);
    }
    final c = t.fill('cardTitle', {'n': 1, 'total': 3, 'title': 'X'});
    expect(c.contains('{'), isFalse);
    final r = t.fill('cardResult', {'title': 'X', 'correct': 1, 'total': 2});
    expect(r.contains('{'), isFalse);
    expect(t.fill('recycleButton', {'count': 2}).contains('{'), isFalse);
    expect(t.fill('recycleProgress', {'n': 1, 'total': 2}).contains('{'), isFalse);
    expect(t.fill('recycleDone', {'total': 2, 'right': 1}).contains('{'), isFalse);
  });

  test('缺键或格式错误抛 FormatException', () {
    expect(() => parseReviewTexts('{'), throwsFormatException);
    expect(() => parseReviewTexts('{"texts":{}}'), throwsFormatException);
    expect(() => parseReviewTexts('[]'), throwsFormatException);
  });
}
