import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_pages.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';
import 'lesson_nav.dart' show tapVisible;

// MA-46-e：错题回收小关入口只在本课有错题时出现。
void main() {
  final raw = File(unitSpecFor(1)!.dataFile!).readAsStringSync();

  Future<Widget> page(Set<String> wrong, List<String> opened) async {
    final catalog = await LessonCatalog.load(
      1,
      (u, k) async => k == LessonStepKind.observe ? raw : null,
    );
    return MaterialApp(
      home: LessonStepsPage(
        lesson: lessonsOfUnit(1).first,
        catalog: catalog,
        openStep: (a, b, c, d) {},
        wrongIds: () => wrong,
        onRecycle: (l, src) => opened.add(src),
      ),
    );
  }

  testWidgets('没有错题：不显示回收入口', (t) async {
    final w = await t.runAsync(() => page({}, []));
    await t.pumpWidget(w!);
    expect(find.byKey(const Key('lesson-step-recycle')), findsNothing);
  });

  testWidgets('有错题：显示入口，点开回调带本课题目数据', (t) async {
    final opened = <String>[];
    final w = await t.runAsync(() => page({'x'}, opened));
    await t.pumpWidget(w!);
    await tapVisible(t, find.byKey(const Key('lesson-step-recycle')));
    expect(opened.length, 1);
    expect(opened.first, isNotEmpty);
  });
}
