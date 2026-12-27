import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/lesson_catalog.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit_loader.dart';

/// EN-T-694：没做过的课，不能被同单元旧关星数点亮三灯。
void main() {
  for (var n = 1; n <= 6; n++) {
    test('unit$n：旧关满星、新课没做过，灯全灭且下一步是学（含快照往返）', () {
      final u = const UnitLoader().parse(
        File('assets/data/pep/unit$n.json').readAsStringSync(),
      );
      final lessons = lessonsOf(u);
      var p = Progress();
      for (final old in u.levels) {
        p.record(old.id, 3);
      }
      // 取回快照后再判。
      p = Progress.fromJson(p.toJson());
      for (final l in lessons) {
        final x = lessonLights(p, l, unit: u);
        expect(
          [x.learn, x.practice, x.challenge],
          [false, false, false],
          reason: '${u.code} lesson ${l.number}',
        );
        expect(lessonPlayDone(p, l, unit: u), isFalse);
        expect(lessonQuizDone(p, l, unit: u), isFalse);
        expect(
          lessonNext(p, l, unit: u, hasLearnContent: true),
          LessonNext.learn,
        );
      }
    });
  }

  test('本课自己步骤的星数仍点亮对应灯，小测没做则小测灯不亮', () {
    final u = const UnitLoader().parse(
      File('assets/data/pep/unit1.json').readAsStringSync(),
    );
    final l = lessonsOf(u).first;
    final p = Progress()..markLearned(l.number);
    for (final s in l.steps) {
      if (s.kind != LessonStepKind.quiz) p.record(s.level.id, 2);
    }
    expect(lessonLearned(p, l, unit: u), isTrue);
    expect(lessonPlayDone(p, l, unit: u), isTrue);
    expect(lessonQuizDone(p, l, unit: u), isFalse);
  });
}
