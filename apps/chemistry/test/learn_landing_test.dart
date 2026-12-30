// C-IN-284：答错「回到学习」落在讲这道题的那一屏，而不是第一个小检查所指的屏。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/lesson_question_loader.dart';
import 'package:lelexue_chemistry/content/question.dart';
import 'package:lelexue_chemistry/learn/learn_data.dart';

LearnLibrary _lib() {
  final out = <String, LearnLesson>{};
  for (var u = 1; u <= 7; u++) {
    final f = File('assets/rj/g9a/learn/unit0$u.json');
    out.addAll(parseLearnUnit(f.readAsStringSync()));
  }
  return out;
}

String _text(Question q) =>
    '${q.prompt}${q.explanation}${q.options[q.answerIndex]}';

void main() {
  final lib = _lib();
  final byLesson = parseLessonQuestions(
    File('assets/rj/g9a/data/chemistry_lesson_questions.json')
        .readAsStringSync(),
  );

  Question q(String lessonKey, String id) =>
      byLesson[lessonKey]!.firstWhere((x) => x.id == id);

  test('每道课内题都能在本课找到落点，且落点是讲解屏', () {
    var n = 0;
    final bad = <String>[];
    for (final e in byLesson.entries) {
      final lesson = lib[e.key];
      if (lesson == null) continue;
      for (final x in e.value) {
        n++;
        final at = lesson.screenFor(_text(x));
        if (at == null) {
          bad.add('${x.id} 找不到落点');
          continue;
        }
        final t = lesson.screens[at].type;
        if (t != LearnScreenType.card && t != LearnScreenType.phenomenon) {
          bad.add('${x.id} 落在 $t');
        }
      }
    }
    expect(n, greaterThan(500));
    expect(bad, isEmpty, reason: bad.take(10).join('\n'));
  });

  test('二氧化锰的作用 → 催化剂探究那一屏', () {
    final lesson = lib['u02.l3']!;
    final at = lesson.screenFor(_text(q('u02.l3', 'lq-u02-l3-f01')))!;
    expect(lesson.screens[at].text, contains('催化剂'));
  });

  test('电解水负极气体 → 讲电解水的屏', () {
    final lesson = lib['u04.l2']!;
    final at = lesson.screenFor(_text(q('u04.l2', 'lq-u04-l2-30')))!;
    expect(lesson.screens[at].text, contains('电解'));
  });

  test('金刚石与石墨差异 → 讲碳单质的屏', () {
    final lesson = lib['u06.l1']!;
    final at = lesson.screenFor(_text(q('u06.l1', 'lq-u06-l1-01')))!;
    expect(lesson.screens[at].text, contains('金刚石'));
  });

  test('没有汉字或对不上时返回 null', () {
    final lesson = lib['u02.l3']!;
    expect(lesson.screenFor(''), isNull);
    expect(lesson.screenFor('abc 123'), isNull);
  });
}
