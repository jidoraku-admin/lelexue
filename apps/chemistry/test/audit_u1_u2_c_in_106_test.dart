import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-106：第二轮核对结论（第 1、2 单元超纲与确认错）原位换题后防回归。
void main() {
  String read(String f) => File('assets/rj/g9a/data/$f').readAsStringSync();
  final unit1 = read('chemistry_unit1_questions.json');
  final lesson = read('chemistry_lesson_questions.json');
  final e1 = read('chemistry_unit2_e1_questions.json');

  test('第 1 单元题不再出现干冰、氧化铜、氯化铁、分解反应选项', () {
    for (final w in ['干冰', '氧化铜', '氯化铁', '"分解反应"']) {
      expect(unit1.contains(w), isFalse, reason: w);
    }
  });

  test('学页题不再出现氦气球、碱性、置换反应、化学方程式配平', () {
    for (final w in ['氦气充气球', '显碱性', '碱性物质', '置换反应', '化学方程式配平']) {
      expect(lesson.contains(w), isFalse, reason: w);
    }
  });

  test('e1-q8 不再用“大气泡冒出”判满', () {
    expect(e1.contains('大气泡'), isFalse);
  });
}
