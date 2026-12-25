// MA-133：单元页顶部「这个单元学了 N / M 课」：0 课、部分、全部学完三种；只说已学。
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

String _text(WidgetTester t) =>
    (t.widget(find.byKey(const Key('unit-learned-progress'))) as Text).data!;

void main() {
  final lessons = lessonsOfUnit(1);
  final ids = lessons.map(learnLessonId).toList();

  testWidgets('0 课：写 0 / M，不含倒计时或落后用语', (t) async {
    await t.pumpWidget(_page(<String>{}, <String>{}));
    await t.pumpAndSettle();
    final s = _text(t);
    expect(s, startsWith('这个单元学了 0 / '));
    expect(s, endsWith(' 课'));
    expect(s.contains('还差') || s.contains('落后') || s.contains('排名'), isFalse);
  });

  testWidgets('部分：学、练、闯都过的第一课算 1 课；只学没练不算', (t) async {
    await t.pumpWidget(_page(_keys([lessons.first]), {ids[0], ids[1]}));
    await t.pumpAndSettle();
    expect(_text(t), startsWith('这个单元学了 1 / '));
  });

  testWidgets('全部学完：N 等于 M', (t) async {
    await t.pumpWidget(_page(_keys(lessons), ids.toSet()));
    await t.pumpAndSettle();
    final m = RegExp(r'学了 (\d+) / (\d+) 课').firstMatch(_text(t))!;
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
