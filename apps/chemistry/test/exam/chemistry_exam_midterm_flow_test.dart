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

Future<void> _flow(WidgetTester t, Key start) async {
  await t.tap(find.byKey(const Key('exam-start')));
  for (var i = 0; i < 600 && find.byKey(const Key('exam-option-0')).evaluate().isEmpty; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
  for (var i = 0; i < 200; i++) {
    await t.tap(find.byKey(const Key('exam-option-0')));
    await t.pump(const Duration(milliseconds: 100));
    final next = find.byKey(const Key('exam-next'));
    if (next.evaluate().isEmpty) break;
    await t.tap(next);
    await t.pump(const Duration(milliseconds: 300));
  }
  await t.tap(find.byKey(const Key('exam-submit')));
  await t.pump(const Duration(milliseconds: 300));
  await t.tap(find.byKey(const Key('exam-confirm-submit')));
  for (var i = 0; i < 600 && find.byKey(const Key('exam-score')).evaluate().isEmpty; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('期中考试走完整场：开始→作答→交卷→看到分数', (t) async {
    final storage = await unlockedStorage(UserId('exam-entry'));
    await _open(t, storage, const Key('chem-midterm-exam'));
    await _flow(t, const Key('exam-start'));
    expect(find.byKey(const Key('exam-score')), findsOneWidget);
    expect(find.byKey(const Key('exam-exit')), findsOneWidget);
  });
}
