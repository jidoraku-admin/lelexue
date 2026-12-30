import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/lessons.dart';
import 'package:lelexue_physics/data/choice_level.dart';

// PH-IN-10：题目按课筛选。
ChoiceLevel _load(String asset) => const ChoiceLevelLoader().parseLevel(
  File('assets/pep/g8a/data/$asset').readAsStringSync(),
);

void main() {
  test('第二章应用关：二/3、二/4 各取 5 题，互不相交', () {
    final level = _load('ch02-sound-application.json');
    final l3 = level.forLesson(lessonKey(2, 3));
    final l4 = level.forLesson(lessonKey(2, 4));
    expect(l3.questions.length, 8); // PH-IN-49 补 1 题；补 2.3.6、2.3.7 共 2 题
    expect(l4.questions.length, 9); // PH-IN-51 补 1 题；PH-IN-49 补 3 题
    expect(l3.questions.every((q) => q.lesson == 'ch02-l3'), isTrue);
    final prompts3 = l3.questions.map((q) => q.prompt).toSet();
    expect(l4.questions.any((q) => prompts3.contains(q.prompt)), isFalse);
  });

  test('第一章应用关：一/2、3、4 各 5 题，均有入口课', () {
    final level = _load('ch01_application.json');
    expect(level.forLesson(lessonKey(1, 2)).questions.length, 7); // 补 1.2.1 共 2 题
    expect(
      level.forLesson(lessonKey(1, 3)).questions.length,
      18,
    ); // PH-IN-49、PH-IN-51；PH-IN-195 补 3 题；PH-IN-201 补 1.3.10 共 4 题，再补 1.3.7、1.3.8 共 2 题
    expect(
      level.forLesson(lessonKey(1, 4)).questions.length,
      10,
    ); // PH-IN-49；PH-IN-195 补 2 题；PH-IN-201 补 1.4.4 共 1 题
    expect(
      level.forLesson(lessonKey(1, 1)).questions.length,
      34,
    ); // PH-IN-49、PH-IN-51；PH-IN-195 补 4 题；PH-IN-201 补 1.1.10、1.1.11 共 6 题
    // PH-IN-195：第 1 课分两组各出一关；PH-IN-201 新增 6 题分到两组各 3 题，互不相交。
    final ga = level.forLesson(lessonKey(1, 1), group: 'a').questions;
    final gb = level.forLesson(lessonKey(1, 1), group: 'b').questions;
    expect([ga.length, gb.length], [17, 17]);
    expect(
      ga
          .map((q) => q.prompt)
          .toSet()
          .intersection(gb.map((q) => q.prompt).toSet()),
      isEmpty,
    );
    expect(dataLevelLesson['ch01-application'], 2);
    expect(lessonExtra['ch01-application'], [1, 3, 4]);
  });

  test('尚未按课标注的题库：筛选返回全部题目，入口不会变空', () {
    // 第五章应用关已按课标注（PH-IN-204 补 5.3.5 共 5 题到 ch05-l3），改用仍无 lesson 字段的第六章密度应用关。
    final level = _load('ch06-density-application.json');
    expect(
      level.forLesson(lessonKey(6, 2)).questions.length,
      level.questions.length,
    );
    final lens = _load('ch05-lens-application.json');
    expect(lens.forLesson(lessonKey(5, 3)).questions.length, 7); // 补 5.3.2 共 2 题
  });

  test('lesson 字段非法时报错', () {
    final source = jsonEncode({
      'id': 'x',
      'type': 'choice',
      'title': 't',
      'feedback': {'correct': 'a', 'wrong': 'b'},
      'questions': [
        {
          'prompt': 'p',
          'options': ['a', 'b'],
          'answer': 0,
          'lesson': 1,
        },
      ],
    });
    expect(
      () => const ChoiceLevelLoader().parseLevel(source),
      throwsA(isA<LevelFormatException>()),
    );
  });
}
