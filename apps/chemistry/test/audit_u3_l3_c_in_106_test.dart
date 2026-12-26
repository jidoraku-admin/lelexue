import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/lesson_question_loader.dart';

/// C-IN-106：第二轮核对结论（T9、T16、E18）第 3 单元第 3 课逐题改后防回归。
void main() {
  final all = parseLessonQuestions(
    File('assets/rj/g9a/data/chemistry_lesson_questions.json')
        .readAsStringSync(),
  ).values.expand((e) => e);
  dynamic q(String id) => all.firstWhere((e) => e.id == id);

  test('lq-u03-l3-14 / 23：符号只表示元素与一个原子，不写“这种物质”', () {
    final a = q('lq-u03-l3-14');
    expect(a.options[a.answerIndex], '一个铜原子');
    expect((a.explanation as String).contains('物质'), isFalse);
    expect((q('lq-u03-l3-23').explanation as String).contains('这种物质'), isFalse);
  });

  test('lq-u03-l3-11：改问原子序数；l3-10 不再出现相对分子质量', () {
    final b = q('lq-u03-l3-11');
    expect(b.options[b.answerIndex], '核电荷数');
    expect((q('lq-u03-l3-10').prompt as String).contains('相对分子质量'), isFalse);
  });
}
