import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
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
}
