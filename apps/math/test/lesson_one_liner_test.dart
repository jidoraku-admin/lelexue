import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/lesson_pages.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/learn/learn_data.dart';

void main() {
  test('40 课每课都有一句话说明', () {
    var n = 0;
    for (var u = 1; u <= 7; u++) {
      final raw = File('assets/pep/g3a/learn/unit0$u.json').readAsStringSync();
      final learn = parseLearnUnit(raw);
      for (final l in lessonsOfUnit(u)) {
        n++;
        final s = lessonOneLiner(l, learn[learnLessonId(l)]);
        expect(s, isNotNull, reason: '${l.unitNo}-${l.lessonNo}');
        expect(s!.trim(), isNotEmpty);
      }
    }
    expect(n, 40);
  });
}
