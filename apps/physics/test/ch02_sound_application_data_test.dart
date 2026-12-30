import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/choice_level.dart';

// 第二章应用关数据（PH-203，决定 0024：题目走数据文件）。已登记 levels.json（PH-2L）。
void main() {
  const loader = ChoiceLevelLoader();

  test('第二章应用关数据：10 题，判题只认正确选项', () {
    final level = loader.parseLevel(
      File('assets/pep/g8a/data/ch02-sound-application.json').readAsStringSync(),
    );
    expect(level.id, 'ch02-sound-application');
    expect(level.questions.length, 47); // PH-IN-51 补 8 题；PH-IN-49 补 10 题，再补 2-5 实践 6 题，再补声波与声速温度 2 题，PH-IN-202 补 2.1.9–2.2.10 共 8 题；PH-IN-201 补 2.3.6、2.3.7、2.5.2 共 3 题
    for (final q in level.questions) {
      for (var i = 0; i < q.options.length; i++) {
        expect(q.judge(i), i == q.correctIndex, reason: q.prompt);
      }
    }
  });

  test('第二章应用关已登记 levels.json（PH-2L）', () {
    final index = loader.parseIndex(
      File('assets/pep/g8a/data/levels.json').readAsStringSync(),
    );
    expect(index.any((e) => e.id == 'ch02-sound-application'), isTrue);
  });

  // PH-IN-9：按课补题，二/3、二/4 各不少于 5 题。
  test('第二章应用关按课拆分：ch02-l3、ch02-l4 各不少于 5 题', () {
    final root = jsonDecode(
            File('assets/pep/g8a/data/ch02-sound-application.json').readAsStringSync())
        as Map<String, dynamic>;
    final qs = (root['questions'] as List).cast<Map<String, dynamic>>();
    for (final l in ['ch02-l3', 'ch02-l4', 'ch02-l5']) {
      expect(qs.where((q) => q['lesson'] == l).length, greaterThanOrEqualTo(5));
    }
    expect(
        qs.every((q) => ['ch02-l1', 'ch02-l2', 'ch02-l3', 'ch02-l4', 'ch02-l5'].contains(q['lesson'])), isTrue);
    expect(qs.map((q) => q['prompt']).toSet().length, qs.length);
  });
}
