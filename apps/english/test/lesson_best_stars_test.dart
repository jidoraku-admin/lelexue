// 课卡的星＝单局最佳星（0～3，与结算页同一算法）；重玩得星更低不降；旧用户的星不变少。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/lesson_catalog.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit_loader.dart';
import 'package:shared/widgets/settlement_panel.dart' show settlementStars;

void main() {
  final unit = const UnitLoader().parse(
    File('assets/data/pep/unit1.json').readAsStringSync(),
  );
  final lesson = lessonsOf(unit).first;

  test('结算得几星，课卡就显示几星（各档正确率）', () {
    for (final (c, t) in [(6, 6), (5, 6), (4, 5), (3, 6), (0, 6)]) {
      final p = Progress();
      recordLessonBest(p, lesson, c, t);
      expect(lessonBestStars(p, lesson, unit: unit), settlementStars(c, t));
    }
  });

  test('重玩得星更低，课卡的星不降', () {
    final p = Progress();
    recordLessonBest(p, lesson, 6, 6);
    expect(recordLessonBest(p, lesson, 3, 6), isFalse);
    expect(lessonBestStars(p, lesson, unit: unit), 3);
    // 重玩得星更高才升
    final q = Progress();
    recordLessonBest(q, lesson, 4, 6);
    final before = lessonBestStars(q, lesson, unit: unit);
    expect(recordLessonBest(q, lesson, 6, 6), isTrue);
    expect(lessonBestStars(q, lesson, unit: unit), greaterThan(before));
  });

  test('旧用户没有最佳星记录：取各步最小星，不比以前少', () {
    final p = Progress();
    for (final s in lesson.steps) {
      p.record(s.level.id, 2);
    }
    expect(lessonBestStars(p, lesson, unit: unit), 2);
    recordLessonBest(p, lesson, 3, 6); // 1 星局
    expect(lessonBestStars(p, lesson, unit: unit), 2); // 取较大者
  });

  test('最佳星不影响「完成」判定：只看各步掌握', () {
    final p = Progress();
    recordLessonBest(p, lesson, 6, 6);
    expect(lessonStars(p, lesson, unit: unit), 0);
  });

  test('最佳星随进度存取', () {
    final p = Progress();
    recordLessonBest(p, lesson, 6, 6);
    final back = Progress.fromJson(p.toJson());
    expect(lessonBestStars(back, lesson, unit: unit), 3);
  });
}
