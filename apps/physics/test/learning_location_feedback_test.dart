import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:lelexue_physics/feedback_entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/feedback/feedback.dart';
import 'package:shared/progress/progress_store.dart';

// 反馈表单没有文字框，靠位置字段定位问题：从入口点开一课的入口，反馈提交带单元和课。
Future<void> _openEntry(WidgetTester t, String key) async {
  t.view.physicalSize = const Size(800, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: buildSubjectEntry(
        userId: UserId('loc-physics'),
        subject: SubjectCode.physics,
        onExit: () {},
        storage: InMemoryProgressStorage(),
        unlockAll: true,
        expandPractice: true,
      ),
    ),
  );
  await t.pumpAndSettle();
  final target = find.byKey(Key(key));
  await t.scrollUntilVisible(
    target,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

void main() {
  setUp(LearningLocation.resetForTest);

  for (final key in ['entry-slice-p1', 'entry-ch01-gauge', 'entry-boss-1']) {
    testWidgets('点开 $key：反馈带单元（课入口还带课）', (t) async {
      final fake = FakeFeedbackClient();
      physicsFeedbackClient = fake;
      await _openEntry(t, key);
      expect(LearningLocation.subject, 'physics');
      expect(LearningLocation.unit, isNotEmpty);
      if (key != 'entry-boss-1') expect(LearningLocation.lesson, isNotEmpty);
      expect(find.byKey(const Key('feedbackButton')), findsWidgets);
      await t.tap(find.byKey(const Key('feedbackButton')).first);
      await t.pumpAndSettle();
      final sheet = t.widget<FeedbackSheet>(find.byType(FeedbackSheet));
      expect((sheet.context.unit ?? ''), isNotEmpty);
      if (key != 'entry-boss-1') expect(sheet.context.lesson, isNotEmpty);
    });
  }
}
