import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/lesson_question_loader.dart';

/// C-IN-106：第一轮 E19 防回归（教材实验活动 4 用坩埚钳夹小木块、小煤块，没有铜片）。
void main() {
  final all = parseLessonQuestions(
    File('assets/rj/g9a/data/chemistry_lesson_questions.json')
        .readAsStringSync(),
  ).values.expand((e) => e);
  dynamic q(String id) => all.firstWhere((e) => e.id == id);

  test('E19：实验活动 4 的题干不含铜片，改写坩埚钳夹小木块小煤块', () {
    final a = q('lq-u07-a4-01');
    expect(a.prompt as String, isNot(contains('铜片')));
    expect(a.prompt as String, contains('坩埚钳'));
    expect(a.options[a.answerIndex], '不同物质的着火点不同');
    final b = q('lq-u07-a4-03');
    expect(b.prompt as String, isNot(contains('铜片')));
    expect(b.prompt as String, contains('小木块'));
  });
}
