// 反馈表单没有文字框，靠位置字段定位问题：从入口走进一课，练里的反馈提交带单元和课。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/feedback/math_feedback.dart';
import 'package:lelexue_math/tools/tool_pages.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/feedback/feedback.dart';

import 'lesson_nav.dart';

void main() {
  setUp(LearningLocation.resetForTest);

  testWidgets('入口 → 第 1 单元 → 第 1 课 → 基础练习：反馈带单元 1、课 1', (t) async {
    final fake = FakeFeedbackClient();
    MathFeedback.client = fake;
    await t.pumpWidget(
      MaterialApp(
        home: mathEntryForTest(
          userId: UserId('loc-test'),
          playIsland1Intro: false,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.byKey(const Key('math-unit01')), 100);
    await t.tap(find.byKey(const Key('math-unit01')));
    await t.pumpAndSettle();
    expect(LearningLocation.unit, '1');
    await enterLessonStep(t, 1, 1);
    expect([LearningLocation.unit, LearningLocation.lesson], ['1', '1']);
    await t.tap(find.byKey(const Key('feedbackButton')).first);
    await t.pumpAndSettle();
    final sheet = t.widget<FeedbackSheet>(find.byType(FeedbackSheet));
    expect(sheet.context.unit, '1');
    expect(sheet.context.lesson, '1');
  });

  testWidgets('小工具页（原来不传位置）：反馈取当前单元', (t) async {
    final fake = FakeFeedbackClient();
    MathFeedback.client = fake;
    LearningLocation.enterUnit('math', '2');
    await t.pumpWidget(
      MaterialApp(home: ToolPage(tool: unitSpecFor(2)!.tool!)),
    );
    await t.tap(find.byKey(const Key('feedbackButton')).first);
    await t.pumpAndSettle();
    final sheet = t.widget<FeedbackSheet>(find.byType(FeedbackSheet));
    expect(sheet.context.unit, '2');
  });
}
