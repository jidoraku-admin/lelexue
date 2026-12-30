import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/unit_loader.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:lelexue_chinese/feedback_entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/feedback/feedback.dart';

import 'toc_fixture.dart';

// 反馈表单没有文字框，靠位置字段定位问题：进入一课的练习页，反馈提交带单元和课。
void main() {
  setUp(LearningLocation.resetForTest);

  testWidgets('单元 → 第 1 课 → 字音配对：反馈带单元、课', (t) async {
    final fake = FakeFeedbackClient();
    chineseFeedbackClient = fake;
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          tocLoader: testTocLoader,
          userId: UserId('loc-ch'),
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
    await t.tap(find.byKey(const ValueKey('step-match')));
    await t.pumpAndSettle();
    expect(LearningLocation.subject, 'chinese');
    expect(LearningLocation.unit, isNotEmpty);
    expect(LearningLocation.lesson, '1');
    await t.tap(find.byKey(const Key('feedbackButton')).first);
    await t.pumpAndSettle();
    final sheet = t.widget<FeedbackSheet>(find.byType(FeedbackSheet));
    expect((sheet.context.unit ?? ''), isNotEmpty);
    expect(sheet.context.lesson, '1');
  });
}
