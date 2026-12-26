import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-106：第一轮报告 §2.3「点燃氢气前验纯」4 题同问，已删 lq-u04-l2-22（a2 课不得少于 10 题，故 lq-u04-a2-06 保留），保留 lq-u04-a2-06、 lq-u04-l2-14 与 u4b-q6。
void main() {
  test('验纯近重复题：被删题不回流，保留题仍在', () {
    final lesson = File('assets/rj/g9a/data/chemistry_lesson_questions.json')
        .readAsStringSync();
    final unit4 = File('assets/rj/g9a/data/chemistry_unit4_questions.json')
        .readAsStringSync();
    for (final id in ["lq-u04-l2-22"]) {
      expect(lesson, isNot(contains('"$id"')), reason: id);
    }
    expect(lesson, contains('"lq-u04-l2-14"'));
    expect(unit4, contains('"u4b-q6"'));
  });
}
