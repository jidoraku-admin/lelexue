import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// PH-IN-9：第一章应用关按课补题校验（docs/product/physics-by-lesson-design.md 第 3、5 节）。
// 每课应用步骤不少于 5 题，题目带 lesson 字段，且同一关内题干不重复。
void main() {
  final root = jsonDecode(
          File('assets/pep/g8a/data/ch01_application.json').readAsStringSync())
      as Map<String, dynamic>;
  final questions = (root['questions'] as List).cast<Map<String, dynamic>>();

  test('每道题都有 lesson 字段，且属于第一章第 1–4 课', () {
    for (final q in questions) {
      expect(['ch01-l1', 'ch01-l2', 'ch01-l3', 'ch01-l4'], contains(q['lesson']),
          reason: q['prompt'] as String);
    }
  });

  for (final lesson in ['ch01-l1', 'ch01-l2', 'ch01-l3', 'ch01-l4']) {
    test('$lesson 应用题不少于 5 题', () {
      final n = questions.where((q) => q['lesson'] == lesson).length;
      expect(n, greaterThanOrEqualTo(5));
    });
  }

  test('题干不重复', () {
    final prompts = questions.map((q) => q['prompt']).toSet();
    expect(prompts.length, questions.length);
  });
}
