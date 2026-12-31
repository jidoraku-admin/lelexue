// 课卡星＝这一课最好的一次得星（0～3，与结算同一口径）；老用户的星只增不减。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/progress/math_progress.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_pages.dart';

void main() {
  final lesson = lessonsOfUnit(2).first;

  test('没有最好得星记录：用本课累计级别垫底，老用户的星不变少', () {
    expect(lessonBestStars(lesson, const {}, cumulative: 0), 0);
    expect(lessonBestStars(lesson, const {}, cumulative: 1), 1);
    expect(lessonBestStars(lesson, const {}, cumulative: 2), 2);
  });

  test('有最好得星记录：取两者较大，最高 3 星', () {
    final done = {bestStarsDoneId(lesson, 3)};
    expect(lessonBestStars(lesson, done, cumulative: 1), 3);
    expect(lessonBestStars(lesson, {bestStarsDoneId(lesson, 1)}, cumulative: 2), 2);
  });

  test('最好得星键随已学事实键压缩上传，取回后不丢', () {
    final facts = {bestStarsDoneId(lesson, 2), learnLessonId(lesson)};
    final back = decodeLearned(encodeLearned(facts));
    expect(back, facts);
    expect(lessonBestStars(lesson, back, cumulative: 0), 2);
  });
}
