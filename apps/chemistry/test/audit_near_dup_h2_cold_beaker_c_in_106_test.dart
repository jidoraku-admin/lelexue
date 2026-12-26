import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-106：第一轮报告 §2.3「氢气燃烧冷烧杯」2 题同问，已删 lq-u04-l2-16，保留 lq-u04-l2-13（实验 4-4）。
void main() {
  test('氢气燃烧冷烧杯近重复题：被删题不回流，保留题仍在', () {
    final lesson = File('assets/rj/g9a/data/chemistry_lesson_questions.json')
        .readAsStringSync();
    expect(lesson, isNot(contains('"lq-u04-l2-16"')));
    expect(lesson, contains('"lq-u04-l2-13"'));
  });
}
