import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:lelexue_physics/exam/physics_exam.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exam.dart' show ExamReadiness;
import 'package:shared/progress/progress_store.dart';

Widget _app(ProgressStorage s) => MaterialApp(
      home: buildSubjectEntry(
        userId: UserId('exam-entry-test'),
        subject: SubjectCode.physics,
        onExit: () {},
        storage: s,
        learnData: Future.value(const {}),
      ),
    );


void main() {
  test('开放条件：范围内每课都学过且练过才就绪；没到只提示还差几课；全解锁恒开放', () {
    ExamReadiness r(bool Function(int, int) ready, {bool unlock = false}) => physicsExamReadiness(
          chapters: [1, 2],
          lessonReady: ready,
          lessonCount: (_) => 3,
          unlockAll: unlock,
        );
    expect(r((c, l) => true).ready, isTrue);
    final part = r((c, l) => c == 1);
    expect(part.ready, isFalse);
    expect(part.remainingLessons, 3);
    expect(r((c, l) => false, unlock: true).ready, isTrue);
  });
  testWidgets('册首页有期末考试入口', (t) async {
    t.view.physicalSize = const Size(800, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(InMemoryProgressStorage()));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.byKey(const Key('entry-final-exam')), 400);
    expect(find.byKey(const Key('entry-final-exam')), findsOneWidget);
  });
}
