import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/chapter_progress.dart';
import 'package:lelexue_physics/core/lessons.dart';
import 'package:lelexue_physics/core/slice_progress.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

// PH-IN-10：入口为 单元 → 课 → 该课掌握步骤。
Widget _app() => MaterialApp(
  home: buildSubjectEntry(
    expandPractice: true,
    userId: UserId('by-lesson-physics'),
    subject: SubjectCode.physics,
    onExit: () {},
    storage: InMemoryProgressStorage(),
    unlockAll: true,
  ),
);

// PH-IN-104：单元页顶部「已完成 N / M 课」；完成＝学完且练到 1 星，闯不计。
Future<void> _pumpUnit(WidgetTester t, ChapterProgress? p, String name) async {
  t.view.physicalSize = const Size(800, 30000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final s = InMemoryProgressStorage();
  final u = UserId(name);
  if (p != null) await ChapterProgressRepository(s, userId: u).save(p);
  await t.pumpWidget(
    MaterialApp(
      home: buildSubjectEntry(
        expandPractice: true,
        userId: u,
        subject: SubjectCode.physics,
        onExit: () {},
        storage: s,
        unlockAll: true,
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  test('课表与设计一致：各章课数', () {
    final counts = <int, int>{};
    for (final e in physicsLessons.entries) {
      counts[e.key] = e.value.length;
    }
    expect(counts, {1: 4, 2: 5, 3: 5, 4: 5, 5: 5, 6: 4});
  });

  testWidgets('每章每课都有课标题；第一章 P1 在第 1 课下', (t) async {
    t.view.physicalSize = const Size(800, 30000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    final p1 = find.byKey(const Key('entry-slice-p1'));
    final l1 = find.byKey(const Key('lesson-1-1'));
    final l2 = find.byKey(const Key('lesson-1-2'));
    expect(l1, findsOneWidget);
    final y1 = t.getTopLeft(l1).dy;
    final yp = t.getTopLeft(p1).dy;
    final y2 = t.getTopLeft(l2).dy;
    expect(yp > y1 && yp < y2, isTrue);
    for (final e in physicsLessons.entries) {
      for (var l = 1; l <= e.value.length; l++) {
        final k = find.byKey(Key('lesson-${e.key}-$l'));
        expect(k, findsOneWidget);
        // 横幅标题会写「接下来学哪一节」，同名最多多一处。
        expect(find.text(lessonTitle(e.key, l)), findsWidgets);
        expect(
          find.descendant(of: k, matching: find.text(lessonTitle(e.key, l))),
          findsOneWidget,
        );
      }
    }
  });

  testWidgets('0 课：已完成 0 / 4 课', (t) async {
    await _pumpUnit(t, null, 'u104-zero');
    expect(
      t.widget<Text>(find.byKey(const Key('unit-learned-1'))).data,
      '已完成 0 / 4 课',
    );
  });

  testWidgets('部分：第 1 课三灯齐亮，已完成 1 / 4 课', (t) async {
    final p = const ChapterProgress()
        .withLessonStep(1, 1, 'learn')
        .withLessonStep(1, 1, 'p1')
        .withSlice(SliceLevel.p1);
    await _pumpUnit(t, p, 'u104-part');
    expect(find.text('已完成 1 / 4 课'), findsOneWidget);
  });

  testWidgets('全部完成：已完成 4 / 4 课', (t) async {
    var p = const ChapterProgress();
    for (final s in SliceLevel.values) {
      p = p.withSlice(s);
    }
    for (var l = 1; l <= 4; l++) {
      p = p.withLessonStep(1, l, 'learn').withLessonStep(1, l, 'p1');
    }
    await _pumpUnit(t, p, 'u104-all');
    expect(find.text('已完成 4 / 4 课'), findsOneWidget);
  });
}
