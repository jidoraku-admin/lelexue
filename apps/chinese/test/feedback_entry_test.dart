import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/feedback_entry.dart';
import 'package:lelexue_chinese/ui/dictation_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart';

// CH-135：报告问题入口挂在玩法页顶栏；位置信息正确，提交带本科模板项。
void main() {
  testWidgets('听写页有入口，不挡操作区，提交带玩法 id 与位置', (tester) async {
    final fake = FakeFeedbackClient();
    chineseFeedbackClient = fake;
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: DictationPage(
          cards: const [
            CharCard(
              char: '清',
              pinyin: 'qīng',
              radical: '氵',
              radicalName: '',
              strokeCount: 11,
              structure: '左右',
              meaning: 'm',
              words: ['清水'],
            ),
          ],
          onSpeak: (_) {},
          onFinished: (_) {},
        ),
      ),
    );
    expect(find.byKey(const Key('feedbackButton')), findsOneWidget);
    expect(find.byKey(const ValueKey('dictation-speak')), findsOneWidget);

    await tester.tap(find.byKey(const Key('feedbackButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('target:拼音')));
    await tester.tap(find.byKey(const Key('kind:答案不对')));
    await tester.tap(find.byKey(const Key('expected:我不确定')));
    await tester.pump();
    await tester.tap(find.text('提交'));
    await tester.pumpAndSettle();

    expect(fake.submitted, hasLength(1));
    final s = fake.submitted.single;
    expect(s.context.subject, 'chinese');
    expect(s.context.targetId, 'dictation');
    expect(s.context.targetKind, FeedbackTargetKind.game);
    expect(s.context.hasPosition, isTrue);
    expect(s.wrongTarget, 'pinyin');
  });

  test('本科模板：字与拼音', () {
    expect(chineseFeedbackTemplates.commonErrors.map((e) => e.id), [
      'char',
      'pinyin',
    ]);
  });
}
