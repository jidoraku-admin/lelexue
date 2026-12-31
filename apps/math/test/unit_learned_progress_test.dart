// MA-133：单元页横幅「已完成 N / M 课」（完成＝学完且练到 1★，与首页同口径）：0 课、部分、全部三种。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_pages.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';

Set<String> _keys(Iterable<LessonSpec> ls) => {
  for (final l in ls)
    for (final k in l.kpIds) ...['$k|1', '$k|2'],
};

Widget _page(Set<String> awarded, Set<String> learned) => MaterialApp(
  home: Scaffold(
    body: LessonListPage(
      unitNo: 1,
      read: (unitNo, kind) async {
        if (kind != LessonStepKind.observe) return null;
        return File(unitSpecFor(unitNo)!.dataFile!).readAsStringSync();
      },
      awardedKeys: () => awarded,
      openStep: (a, b, c, d) {},
      unlockAll: true,
      learned: () => learned,
    ),
  ),
);

String _text(WidgetTester t) => (t.widget(
  find.byWidgetPredicate(
    (w) => w is Text && RegExp(r'^已完成 \d+ / \d+ 课$').hasMatch(w.data ?? ''),
  ),
) as Text).data!;

void main() {
  final lessons = lessonsOfUnit(1);
  final ids = lessons.map(learnLessonId).toList();

  testWidgets('0 课：写 0 / M，不含倒计时或落后用语', (t) async {
    await t.pumpWidget(_page(<String>{}, <String>{}));
    await t.pumpAndSettle();
    final s = _text(t);
    expect(s, startsWith('已完成 0 / '));
    expect(s, endsWith(' 课'));
    expect(s.contains('还差') || s.contains('落后') || s.contains('排名'), isFalse);
  });

  testWidgets('部分：学完且练到 1★ 的第一课算 1 课；只学没练不算', (t) async {
    await t.pumpWidget(_page(_keys([lessons.first]), {ids[0], ids[1]}));
    await t.pumpAndSettle();
    expect(_text(t), startsWith('已完成 1 / '));
  });

  testWidgets('全部学完：N 等于 M', (t) async {
    await t.pumpWidget(_page(_keys(lessons), ids.toSet()));
    await t.pumpAndSettle();
    final m = RegExp(r'已完成 (\d+) / (\d+) 课').firstMatch(_text(t))!;
    expect(m.group(1), m.group(2));
    expect(int.parse(m.group(2)!) > 0, isTrue);
  });

  for (final (name, size) in [
    ('390x844', const Size(390, 844)),
    ('1280x800', const Size(1280, 800)),
  ]) {
    testWidgets('golden：部分学完 $name', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_page(_keys([lessons.first]), {ids[0], ids[1]}));
      await t.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/ma133_unit_progress_$name.png'),
      );
    });
  }
}
