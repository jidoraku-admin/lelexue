// EN-T-760：单元测试、期中测试的页面金图（入口、作答、结果；360×640 手机尺寸）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/exam/english_exam_data.dart';
import 'package:lelexue_english/exam/english_exam_flow.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exam.dart';
import 'package:shared/progress/progress_store.dart';

Future<String> _read(String f) async => File(f).readAsStringSync();

Future<void> _pump(WidgetTester t, ExamScope scope, List<int> units, String title) async {
  t.view.physicalSize = const Size(360, 640);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final spec = (await t.runAsync(() => loadEnglishExamSpec(_read)))!;
  final bank = (await t.runAsync(() => loadEnglishExamBank(units, _read)))!;
  await t.pumpWidget(MaterialApp(
    home: RepaintBoundary(
      key: const ValueKey('golden'),
      child: EnglishExamFlow(
        scope: scope,
        title: title,
        spec: spec,
        bank: bank,
        userId: UserId('stu-golden'),
        storage: InMemoryProgressStorage(),
        readiness: const ExamReadiness(ready: true, remainingLessons: 0),
        onStudyLesson: (_) {},
        onExit: () {},
        seedOf: () => 3,
        nowIso: () => '2026-12-30T00:00:00Z',
      ),
    ),
  ));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('单元测试：入口、作答、结果金图', (t) async {
    await _pump(t, ExamScope.unit('u01'), [1], '单元测试');
    await expectLater(find.byKey(const ValueKey('golden')), matchesGoldenFile('../goldens/exam_unit_entry.png'));
    await t.tap(find.byKey(const Key('exam-start')));
    await t.pumpAndSettle();
    await expectLater(find.byKey(const ValueKey('golden')), matchesGoldenFile('../goldens/exam_unit_question.png'));
    await t.tap(find.byKey(const Key('exam-submit')).first);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('exam-confirm-submit')));
    await t.pumpAndSettle();
    await expectLater(find.byKey(const ValueKey('golden')), matchesGoldenFile('../goldens/exam_unit_result.png'));
  });

  testWidgets('期中测试：入口金图', (t) async {
    await _pump(t, const ExamScope.midterm(), [1, 2, 3], '期中测试');
    await expectLater(find.byKey(const ValueKey('golden')), matchesGoldenFile('../goldens/exam_midterm_entry.png'));
  });
}
