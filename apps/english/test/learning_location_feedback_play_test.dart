import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/feedback_entry.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 反馈表单没有文字框，靠位置字段定位问题：学（讲解）与练里的反馈按钮，提交内容的单元、课不能为空。
Future<void> _submitOne(WidgetTester t) async {
  await t.tap(find.byKey(const Key('feedbackButton')));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('target:题目')));
  await t.tap(find.byKey(const Key('kind:答案不对')));
  await t.tap(find.byKey(const Key('expected:我不确定')));
  await t.pump();
  await t.tap(find.text('提交'));
  await t.pumpAndSettle();
}

void main() {
  setUp(LearningLocation.resetForTest);

  Future<void> openList(WidgetTester t) async {
    t.view.physicalSize = const Size(800, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        home: LessonListPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('练和玩：展开更多玩法点开，位置带单元和课，反馈带单元和课', (t) async {
    SharedPreferences.setMockInitialValues({});
    final fake = FakeFeedbackClient();
    englishFeedbackClient = fake;
    await openList(t);
    await t.tap(find.byKey(const ValueKey<String>('lesson-1')));
    await t.pumpAndSettle();
    final play = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('play-1-'),
    );
    if (play.evaluate().isNotEmpty) {
      await t.tap(play.first);
    } else {
      await t.tap(find.byKey(const ValueKey<String>('practice-1')));
    }
    await t.pumpAndSettle();
    expect(LearningLocation.lesson, '1');
    expect(LearningLocation.unit, isNotEmpty);
    expect(find.byKey(const Key('feedbackButton')), findsWidgets);
    await _submitOne(t);
    final j = fake.submitted.single.toJson();
    expect((j['unit'] as String?) ?? '', isNotEmpty);
    expect(j['lesson'], '1');
  });
}
