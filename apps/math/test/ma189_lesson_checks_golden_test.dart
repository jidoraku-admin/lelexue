// MA-189：做完基础练习、应用挑战后，课程页各行的 ✓ 截图（golden），刷新（重建）后同样显示。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_pages.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';
import 'lesson_nav.dart' show tapVisible;

Widget _page(Set<String> learned) => MaterialApp(
  home: Scaffold(
    body: LessonListPage(
      unitNo: 1,
      read: (unitNo, kind) async => kind == LessonStepKind.observe
          ? File(unitSpecFor(unitNo)!.dataFile!).readAsStringSync()
          : null,
      awardedKeys: () => const <String>{},
      openStep: (l, k, s, n) {},
      unlockAll: true,
      learned: () => learned,
    ),
  ),
);

void main() {
  testWidgets('课程页：练习、应用挑战做完后 ✓ 截图；重建后仍在', (t) async {
    t.view.physicalSize = const Size(800, 1200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final first = lessonsOfUnit(1).first;
    final done = <String>{practiceDoneId(first), dareDoneId(first)};
    for (var round = 0; round < 2; round++) {
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(_page(done));
      await t.pumpAndSettle();
      await tapVisible(t, find.byKey(const Key('math-lesson-1-1')));
      await t.pumpAndSettle();
      for (final k in ['lesson-step-observe', 'lesson-step-challenge']) {
        expect(
          find.descendant(of: find.byKey(Key(k)), matching: find.text('✓')),
          findsOneWidget,
          reason: '$k 第 ${round + 1} 次',
        );
      }
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma189_lesson_checks.png'),
    );
  });
}
