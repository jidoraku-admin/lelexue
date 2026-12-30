import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:lelexue_chemistry/slices/report_entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/feedback/feedback.dart';
import 'package:shared/progress/progress_store.dart';

import 'support/unlocked_storage.dart';

// 反馈表单没有文字框，靠位置字段定位问题：从入口点开一课的学、练，反馈提交带单元和课。
void main() {
  setUp(LearningLocation.resetForTest);

  Future<void> openEntry(WidgetTester t, ProgressStorage s) async {
    t.view.physicalSize = const Size(800, 9000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('loc-chem'),
          storage: s,
          subject: SubjectCode.chemistry,
          onExit: () {},
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  for (final what in ['学', '现象预测']) {
    testWidgets('点开课里的「$what」：反馈带单元和课', (t) async {
      final fake = FakeFeedbackClient();
      chemistryFeedbackClient = fake;
      final s = await unlockedStorage(UserId('loc-chem'));
      await openEntry(t, s);
      final target = what == '学'
          ? find.byKey(const Key('chem-lesson-u01.l1-learn'))
          : find.textContaining(what);
      await findInEntry(t, target);
      await t.tap(target.first);
      await t.pumpAndSettle();
      expect(LearningLocation.subject, 'chemistry');
      expect(LearningLocation.unit, isNotEmpty);
      expect(LearningLocation.lesson, isNotEmpty);
      expect(find.byKey(const Key('feedbackButton')), findsWidgets);
      await t.tap(find.byKey(const Key('feedbackButton')).first);
      await t.pumpAndSettle();
      final sheet = t.widget<FeedbackSheet>(find.byType(FeedbackSheet));
      expect(sheet.context.unit, isNotEmpty);
      expect(sheet.context.lesson, isNotEmpty);
    });
  }
}
