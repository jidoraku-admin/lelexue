// MA-303：每课「闯」地图上的关 = 本课有题的操作玩法，不被静默截断；课表声明的主玩法一定在内。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_pages.dart';
import 'package:lelexue_math/units/unit_manifest.dart';

void main() {
  test('每课闯地图的关数 = 本课操作玩法数（不超过上限），主玩法在内', () async {
    var lessons = 0;
    for (final spec in mathUnitManifest) {
      if (spec.dataFile == null) continue;
      Future<String?> read(int u, LessonStepKind k) async {
        String? f;
        switch (k) {
          case LessonStepKind.observe:
            f = spec.dataFile;
          case LessonStepKind.apply:
            f = spec.applyDataFile;
          default:
            f = spec.stepFiles[k.name];
        }
        if (f == null) return null;
        final file = File(f);
        return file.existsSync() ? file.readAsString() : null;
      }

      final catalog = await LessonCatalog.load(spec.unitNo, read);
      for (final lesson in lessonsOfUnit(spec.unitNo)) {
        final steps = catalog.stepsOf(lesson);
        final ops = steps
            .where((k) => k != LessonStepKind.observe && k != LessonStepKind.apply)
            .toList();
        final kinds = challengeKindsOf(steps);
        final tag = 'u${lesson.unitNo}l${lesson.lessonNo}';
        if (ops.isNotEmpty) {
          expect(ops.length, lessThanOrEqualTo(kMaxChallengeStages),
              reason: '$tag 操作玩法超过地图上限，会被截断：$ops');
          expect(kinds, ops, reason: '$tag 闯地图应含全部操作玩法');
        }
        final main = mainGameKind(lesson, steps);
        if (main != null) {
          expect(kinds, contains(main), reason: '$tag 主玩法 $main 不在闯地图里');
        }
        lessons++;
      }
    }
    expect(lessons, greaterThan(30));
  });
}
