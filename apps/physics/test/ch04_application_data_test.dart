import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/choice_level.dart';

// 第四章应用关「镜子迷宫」数据（PH-406，决定 0024）。已登记 levels.json。
void main() {
  const loader = ChoiceLevelLoader();
  late ChoiceLevel level;

  setUpAll(() {
    level = loader.parseLevel(
      File('assets/pep/g8a/data/ch04-application.json').readAsStringSync(),
    );
  });

  test('2★ 判定：34 题，每题 4 个互不相同选项，判题只认正确项', () {
    expect(level.id, 'ch04-application');
    expect(level.questions.length, 34); // PH-IN-203 补 4.2.8、4.3.6、4.5.6 共 11 题；PH-IN-201 补 4.3.1、4.5.3 共 3 题
    for (final q in level.questions) {
      expect(q.options.length, 4, reason: q.prompt);
      expect(q.options.toSet().length, q.options.length, reason: q.prompt);
      for (var i = 0; i < q.options.length; i++) {
        expect(q.judge(i), i == q.correctIndex, reason: q.prompt);
      }
    }
  });

  test('已登记 levels.json（PH-406）', () {
    final index = loader.parseIndex(
      File('assets/pep/g8a/data/levels.json').readAsStringSync(),
    );
    expect(index.any((e) => e.id == 'ch04-application'), isTrue);
  });

  // PH-IN-9：按课补题，四/2、四/3 各不少于 5 题，题干不重复。
  test('第四章应用关按课拆分：ch04-l2、ch04-l3 各不少于 5 题', () {
    final root = jsonDecode(
            File('assets/pep/g8a/data/ch04-application.json').readAsStringSync())
        as Map<String, dynamic>;
    final qs = (root['questions'] as List).cast<Map<String, dynamic>>();
    for (final l in ['ch04-l2', 'ch04-l3']) {
      expect(qs.where((q) => q['lesson'] == l).length, greaterThanOrEqualTo(5));
    }
    expect(qs.every((q) => q['lesson'] != null), isTrue);
    expect(qs.map((q) => q['prompt']).toSet().length, qs.length);
  });
}
