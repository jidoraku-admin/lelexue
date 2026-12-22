import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/ui/learn_page.dart';
import 'package:shared/widgets/lx_ui.dart';

import 'volume_paths.dart';

/// CH-91：「学」页用共通 LessonScaffold 的进度条（含游标），390 与 1280 都有。
void main() {
  final unit1 = UnitLearn.fromJson(
    jsonDecode(
      File('$testVolumeDir/chinese-learn-unit1.json').readAsStringSync(),
    ) as Map<String, dynamic>,
  );
  for (final size in [const Size(390, 844), const Size(1280, 800)]) {
    testWidgets('学页有进度条 ${size.width.toInt()}', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: LearnPage(lesson: unit1.forLesson(1)!, onComplete: () {}),
        ),
      );
      await t.pump();
      expect(find.byType(LessonProgressBar), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('learn-next')));
      await t.pump();
      expect(find.byType(LessonProgressBar), findsOneWidget);
    });
  }
}
