import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-106：第一轮报告 §2.3「生石灰放热」3 题同问，已删 lq-u07-l1-19、lq-u07-l1-30，保留 u7b-q5。
void main() {
  test('生石灰放热近重复题：被删题不回流，保留题仍在', () {
    final lesson = File('assets/rj/g9a/data/chemistry_lesson_questions.json')
        .readAsStringSync();
    final unit7 = File('assets/rj/g9a/data/chemistry_unit7_questions.json')
        .readAsStringSync();
    expect(lesson, isNot(contains('"lq-u07-l1-19"')));
    expect(lesson, isNot(contains('"lq-u07-l1-30"')));
    expect(unit7, contains('"u7b-q5"'));
  });
}
