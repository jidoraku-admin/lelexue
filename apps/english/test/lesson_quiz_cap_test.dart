import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/lesson_catalog.dart';

void main() {
  test('本课小测只留少量巩固（EN-T-386）', () {
    expect(lessonQuizMax, 6);
    expect(lessonQuizPick(const []), isEmpty);
  });
}
