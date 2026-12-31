// MA-300 第 4 项（上轮「没查到」）：没学完这一课时，「练」「闯」是锁定的，
// 点击只弹提示、不进入练习。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_pages.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';
import 'lesson_nav.dart' show tapVisible;

void main() {
  final raw = File(unitSpecFor(1)!.dataFile!).readAsStringSync();
  final learnRaw = File('assets/pep/g3a/learn/unit01.json').readAsStringSync();

  Future<Widget> page(Set<String> learned, List<String> opened) async {
    final catalog = await LessonCatalog.load(
      1,
      (u, k) async => k == LessonStepKind.observe ? raw : null,
    );
    final lesson = lessonsOfUnit(1).first;
    final learn = parseLearnUnit(learnRaw).values.first;
    return MaterialApp(
      home: Scaffold(
        body: LessonStepsPage(
          lesson: lesson,
          catalog: catalog,
          learn: learn,
          learned: () => learned,
          openStep: (a, b, c, d) => opened.add('step'),
          openChallenge: (a, b, c, d) => opened.add('challenge'),
        ),
      ),
    );
  }

  for (final size in const [Size(360, 640), Size(1905, 840)]) {
    testWidgets('未学完：练、闯点击只弹提示 ($size)', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final opened = <String>[];
      final w = await t.runAsync(() => page({}, opened));
      await t.pumpWidget(w!);
      final practice = find.byKey(const Key('lesson-step-observe'));
      expect(practice, findsOneWidget);
      await tapVisible(t, practice);
      await t.pump();
      expect(find.byKey(const Key('learn-first-toast')), findsOneWidget);
      await tapVisible(t, find.byKey(const Key('lesson-step-challenge')));
      await t.pump();
      expect(opened, isEmpty);
    });
  }
}
