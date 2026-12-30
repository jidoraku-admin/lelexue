import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import '../support/units_without_story_films.dart';
import '../support/unlocked_storage.dart';

Future<void> _open(WidgetTester t, ProgressStorage storage, Key key) async {
  t.view.physicalSize = const Size(800, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  useUnitsWithoutStoryFilms(t);
  await t.pumpWidget(MaterialApp(
    home: buildSubjectEntry(
      userId: UserId('exam-entry'),
      storage: storage,
      subject: SubjectCode.chemistry,
      onExit: () {},
    ),
  ));
  for (var i = 0; i < 5; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  await findInEntry(t, find.byKey(key));
  await t.ensureVisible(find.byKey(key));
  await t.pump(const Duration(milliseconds: 200));
  await t.tap(find.byKey(key));
  for (var i = 0; i < 600 && find.byKey(const Key('exam-start')).evaluate().isEmpty; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('册首页「期中考试」→ 入口页，范围是前四个单元；没学完只提示', (t) async {
    await _open(t, InMemoryProgressStorage(), const Key('chem-midterm-exam'));
    expect(find.byKey(const Key('exam-start')), findsOneWidget);
    expect(find.byKey(const Key('exam-not-ready')), findsOneWidget);
    expect(find.textContaining('共 4 个单元'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 300));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await expectLater(find
            .ancestor(
                of: find.byKey(const Key('exam-start')),
                matching: find.byType(Scaffold))
            .first,
        matchesGoldenFile('goldens/exam_intro_midterm_not_ready.png'));
  });
}
