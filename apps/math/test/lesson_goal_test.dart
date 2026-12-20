// MA-51：课页第一屏显示本课学习目标（数据驱动）；缺数据不报错、不显示。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_pages.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final raw = File(unitSpecFor(1)!.dataFile!).readAsStringSync();

  Future<Widget> page(LessonSpec lesson) async {
    final catalog = await LessonCatalog.load(
      lesson.unitNo,
      (u, k) async => k == LessonStepKind.observe ? raw : null,
    );
    return MaterialApp(
      home: LessonStepsPage(
        lesson: lesson,
        catalog: catalog,
        openStep: (a, b, c) {},
      ),
    );
  }

  test('第一单元每课都有以「学完你能」开头的目标', () {
    for (final l in lessonsOfUnit(1)) {
      final g = lessonGoal(l.unitNo, l.lessonNo);
      expect(g, isNotNull, reason: '${l.unitNo}-${l.lessonNo}');
      expect(g, startsWith('学完你能'));
    }
  });

  testWidgets('第一屏显示本课目标', (t) async {
    final w = await t.runAsync(() => page(lessonsOfUnit(1).first));
    await t.pumpWidget(w!);
    expect(find.byKey(const Key('lesson-goal')), findsOneWidget);
    expect(find.text(lessonGoal(1, 1)!), findsOneWidget);
  });

  testWidgets('缺目标数据的课不显示也不报错', (t) async {
    final l = mathLessonManifest.firstWhere(
      (l) => lessonGoal(l.unitNo, l.lessonNo) == null,
    );
    final w = await t.runAsync(() => page(l));
    await t.pumpWidget(w!);
    expect(find.byKey(const Key('lesson-goal')), findsNothing);
    expect(t.takeException(), isNull);
  });
}
