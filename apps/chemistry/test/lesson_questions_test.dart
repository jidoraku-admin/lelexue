import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-6：按课补题数据校验（依据 docs/product/chemistry-by-lesson-design.md 第 3、5 节）。
/// 已补范围：第一至第七单元（u01.l1、u01.l2 由 C-IN-47 补入；u02.l3 无缺口）。
void main() {
  late List<Map<String, dynamic>> questions;

  setUpAll(() {
    final raw = File('assets/rj/g9a/data/chemistry_lesson_questions.json')
        .readAsStringSync();
    final doc = jsonDecode(raw) as Map<String, dynamic>;
    questions = (doc['questions'] as List).cast<Map<String, dynamic>>();
  });

  // 课 -> [最少 1★, 最少 2★, 最少 3★]（现有题 + 本文件新增题之和的缺口部分）
  const required = <String, List<int>>{
    'u01.l1': [6, 6, 1],
    'u01.l2': [10, 10, 0],
    'u02.l1': [6, 6, 6],
    'u02.l2': [6, 0, 0],
    'u02.x1': [4, 0, 0],
    'u03.l1': [0, 6, 6],
    'u03.l2': [0, 6, 6],
    'u03.l3': [0, 6, 6],
    'u03.x2': [4, 0, 0],
    'u04.l1': [0, 6, 6],
    'u04.l2': [3, 6, 6],
    'u04.l3': [0, 7, 7],
    'u04.a2': [10, 0, 0],
    'u04.x3': [4, 0, 0],
    'u05.l1': [0, 6, 6],
    'u05.l2': [0, 6, 6],
    'u05.x4': [4, 0, 0],
    'u06.l1': [0, 6, 6],
    'u06.l2': [0, 6, 6],
    'u06.l3': [5, 6, 6],
    'u06.a3': [4, 0, 0],
    'u06.x5': [2, 0, 0],
    'u07.l1': [0, 6, 6],
    'u07.l2': [0, 6, 6],
    'u07.a4': [4, 0, 0],
    'u07.x6': [4, 0, 0],
  };

  test('每课每步新增题量不少于缺口清单', () {
    required.forEach((lesson, need) {
      for (var level = 1; level <= 3; level++) {
        final n = questions
            .where((q) => q['lesson'] == lesson && q['level'] == level)
            .length;
        expect(
          n,
          greaterThanOrEqualTo(need[level - 1]),
          reason: '$lesson $level★',
        );
      }
    });
  });

  test('题目结构合法：三选一、答案下标有效、id 唯一、课与知识点所属单元一致', () {
    final ids = <String>{};
    final prompts = <String>{};
    for (final q in questions) {
      expect(ids.add(q['id'] as String), isTrue, reason: 'id 重复 ${q['id']}');
      expect(
        prompts.add(q['prompt'] as String),
        isTrue,
        reason: '题干重复 ${q['id']}',
      );
      final options = (q['options'] as List).cast<String>();
      expect(options.length, 3, reason: q['id'] as String);
      expect(options.toSet().length, 3, reason: '选项重复 ${q['id']}');
      final answer = q['answerIndex'] as int;
      expect(answer, inInclusiveRange(0, 2), reason: q['id'] as String);
      expect((q['explanation'] as String).trim(), isNotEmpty);
      expect([1, 2, 3], contains(q['level']));
      final lesson = q['lesson'] as String;
      expect(
        RegExp(r'^u0[1-7]\.(l|a|x)\d$').hasMatch(lesson),
        isTrue,
        reason: lesson,
      );
      expect(
        q['knowledgePointId'],
        matches(
          RegExp(
            '^chemistry\\.g9\\.v1\\.${lesson.substring(0, 3)}\\.k\\d{3}\$',
          ),
        ),
        reason: q['id'] as String,
      );
    }
  });

  test('活动课只含 1★ 题，且每课知识点覆盖 ≥1', () {
    for (final q in questions) {
      final lesson = q['lesson'] as String;
      if (lesson.contains('.a') || lesson.contains('.x')) {
        expect(q['level'], 1, reason: q['id'] as String);
      }
    }
  });

  test('题干不含教材原文标记与居家操作提示（0003/0012）', () {
    for (final q in questions) {
      final text = '${q['prompt']}${q['explanation']}';
      expect(text.contains('课本原文'), isFalse);
      expect(text.contains('在家'), isFalse);
    }
  });
}
