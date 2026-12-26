import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/domain/lesson_catalog.dart';

void main() {
  test('本课小测只留少量巩固（EN-T-386）', () {
    expect(lessonQuizMax, 6);
    expect(lessonQuizPick(const []), isEmpty);
  });

  test('听选、补全对话每课最多 6 道，不足 6 道不动', () {
    final src = jsonEncode({
      'questions': [
        for (var i = 0; i < 10; i++) {'id': 'q$i', 'lesson': 1},
        {'id': 'x', 'lesson': 2},
      ],
    });
    expect(filterBankByLesson(src, 1, max: lessonQuizMax).$2, 6);
    expect(filterBankByLesson(src, 1).$2, 10);
    expect(filterBankByLesson(src, 2, max: lessonQuizMax).$2, 1);
  });

  test('本课题数不足一组时用前面课的题补齐，不补后面课（EN-T-490④）', () {
    final src = jsonEncode({
      'questions': [
        {'id': 'a1', 'lesson': 1},
        {'id': 'a2', 'lesson': 1},
        {'id': 'b1', 'lesson': 2},
        {'id': 'c1', 'lesson': 3},
      ],
    });
    expect(filterBankByLesson(src, 2, minCount: 3).$2, 3);
    expect(filterBankByLesson(src, 1, minCount: 3).$2, 2);
    expect(filterBankByLesson(src, 3, minCount: 3).$2, 3);
    expect(filterBankByLesson(src, 2).$2, 1);
  });

  Question cq(String id) => Question(
    id: id,
    prompt: id,
    options: const ['a', 'b'],
    answer: 0,
    explanation: '',
  );

  test('本课小测不取认读那一批题（EN-T-392⑨）', () {
    final words = [cq('w1'), cq('w2')];
    final got = lessonQuizCandidates(words, [cq('s1')], [cq('u1')]);
    expect(got.map((q) => q.id), ['s1', 'u1']);
  });

  test('句型与运用不足 2 道时退回含认读题，小测仍可出现', () {
    final got = lessonQuizCandidates([cq('w1'), cq('w2')], [cq('s1')], []);
    expect(got.map((q) => q.id), ['w1', 'w2', 's1']);
  });
}
