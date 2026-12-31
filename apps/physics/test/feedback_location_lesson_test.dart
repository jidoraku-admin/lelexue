import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/feedback/feedback.dart';

// 反馈要带课：章末项（Boss、复习）不属于某一课，课记为「<单元>-end」，不留空。
void main() {
  setUp(LearningLocation.resetForTest);

  testWidgets('点章 Boss 入口后，学习位置带单元和课（章末）', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('test-student'),
          subject: SubjectCode.physics,
          onExit: () {},
          learnData: Future.value(const {}),
        ),
      ),
    );
    await tester.scrollUntilVisible(find.text('第一章 章 Boss：机械运动综合挑战'), 600);
    await tester.ensureVisible(find.text('第一章 章 Boss：机械运动综合挑战'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('第一章 章 Boss：机械运动综合挑战'));
    await tester.pumpAndSettle();
    expect(LearningLocation.unit, 'ch01');
    expect(LearningLocation.lesson, 'ch01-end');
    // 反馈上下文：按钮没自己传课时，由学习位置补上。
    final c = LearningLocation.fill(
      FeedbackContext(
        subject: 'physics',
        targetKind: FeedbackTargetKind.game,
        targetId: 'boss',
        sceneId: 'boss:r1',
      ),
    );
    expect(c.unit, 'ch01');
    expect(c.lesson, 'ch01-end');
  });

  testWidgets('横幅「继续学习」直达后，学习位置也带单元和课', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('test-student'),
          subject: SubjectCode.physics,
          onExit: () {},
          learnData: Future.value(const {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(LearningLocation.lesson, isNull);
    await tester.tap(find.byKey(const Key('physics-continue')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(LearningLocation.unit, 'ch01');
    expect(LearningLocation.lesson, isNotNull);
  });
}
