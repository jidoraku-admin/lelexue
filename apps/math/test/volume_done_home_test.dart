// 整册学完：首页显示「本册学完啦」卡（学练闯灯全亮）；已考过期末则显示成绩与「换题重考」。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/catalog/math_catalog.dart';
import 'package:lelexue_math/exam/math_exam_data.dart';
import 'package:lelexue_math/learn/learn_state.dart';
import 'package:lelexue_math/progress/progress_scope.dart';
import 'package:lelexue_math/unit01/unit01_loader.dart' show loadMathAsset;
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_pages.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exam.dart';
import 'package:shared/progress/progress_store.dart';

import 'lesson_nav.dart';

Future<void> _pump(
  WidgetTester tester,
  Size size, {
  required Set<String> learned,
  int? finalScore,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  final storage = InMemoryProgressStorage();
  final user = UserId('vol-done');
  final scope = MathCatalogRegistry.isInstalled
      ? MathProgressScope(
          edition: MathCatalogRegistry.current.edition,
          volume: MathCatalogRegistry.current.volume,
        )
      : const MathProgressScope.legacy();
  await LearnStateRepository(storage, userId: user, scope: scope).save(learned);
  if (finalScore != null) {
    final spec = (await tester.runAsync(() => loadMathExamSpec(loadMathAsset)))!;
    await ExamHistoryStore(
      storage: storage,
      subject: SubjectCode.math,
      userId: user,
      bookId: spec.bookId,
    ).saveAttempt(
      const ExamScope.final_(),
      ExamAttempt(
        seed: 1,
        takenAt: '2026-12-31T00:00:00Z',
        score: finalScore,
        questionIds: const ['q1'],
        kp: const {},
      ),
    );
  }
  await tester.pumpWidget(
    MaterialApp(
      home: mathEntryForTest(
        userId: user,
        storage: storage,
        playIsland1Intro: false,
        unlockAllLessons: true,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Set<String> _all() => {
  for (final l in mathLessonManifest) ...[
    learnLessonId(l),
    practiceDoneId(l),
    dareDoneId(l),
  ],
};

void main() {
  for (final size in const [Size(360, 640), Size(1905, 840)]) {
    testWidgets('40 课灯全亮：首页出现「本册学完啦」和去期末考试 $size', (t) async {
      await _pump(t, size, learned: _all());
      expect(find.byKey(const Key('volume-done-card')), findsOneWidget);
      expect(find.text('本册学完啦！休息一下，看看远处吧。'), findsOneWidget);
      expect(find.byKey(const Key('volume-done-exam')), findsOneWidget);
      expect(find.byKey(const Key('volume-done-score')), findsNothing);
    });

    testWidgets('已考过期末：显示成绩与换题重考 $size', (t) async {
      await _pump(t, size, learned: _all(), finalScore: 88);
      expect(find.byKey(const Key('volume-done-card')), findsOneWidget);
      expect(find.text('期末考试 88 分'), findsOneWidget);
      expect(find.byKey(const Key('volume-done-retake')), findsOneWidget);
      expect(find.byKey(const Key('volume-done-exam')), findsNothing);
    });

    testWidgets('缺一课的学灯：不显示 $size', (t) async {
      final learned = _all()..remove(learnLessonId(mathLessonManifest.last));
      await _pump(t, size, learned: learned);
      expect(find.byKey(const Key('volume-done-card')), findsNothing);
    });
  }
}
