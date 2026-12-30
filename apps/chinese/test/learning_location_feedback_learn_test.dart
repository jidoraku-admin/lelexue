import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/unit_loader.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:lelexue_chinese/feedback_entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/feedback/feedback.dart';

import 'toc_fixture.dart';

// 「学」页的反馈带课和第几屏，管理员端能对到具体哪一屏。
void main() {
  setUp(LearningLocation.resetForTest);

  testWidgets('第 1 课「学」：反馈带课和第几屏', (t) async {
    final fake = FakeFeedbackClient();
    chineseFeedbackClient = fake;
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          tocLoader: testTocLoader,
          userId: UserId('loc-ch-learn'),
          subject: SubjectCode.chinese,
          onExit: () {},
          loader: () => loadUnitData(1),
        ),
      ),
    );
    await t.pumpAndSettle();
    // 真实资源读取不走假时钟：给它一点真实时间，再继续排帧（题库加了知识点字段后文件更大，时序更紧）。
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 800)),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('step-learn')));
    await t.pumpAndSettle();
    expect(LearningLocation.subject, 'chinese');
    expect(LearningLocation.unit, isNotEmpty);
    expect(LearningLocation.lesson, '1');
    await t.tap(find.byKey(const Key('feedbackButton')).first);
    await t.pumpAndSettle();
    final sheet = t.widget<FeedbackSheet>(find.byType(FeedbackSheet));
    expect((sheet.context.unit ?? ''), isNotEmpty);
    expect(sheet.context.lesson, '1');
    expect(sheet.context.sceneId, 'learn:s1');
  });
}
