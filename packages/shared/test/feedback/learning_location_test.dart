import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart';

FeedbackContext _bare(String subject) => FeedbackContext(
  subject: subject,
  targetKind: FeedbackTargetKind.game,
  targetId: 'g1',
);

void main() {
  setUp(LearningLocation.resetForTest);

  test('进入课后，没传单元和课的上下文被补齐', () {
    LearningLocation.enterLesson('math', 'u3', 'l2');
    LearningLocation.setPage('q7');
    final c = LearningLocation.fill(_bare('math'));
    expect([c.unit, c.lesson, c.sceneId], ['u3', 'l2', 'q7']);
  });

  test('接入方自己传的值不被覆盖；换科不串位置', () {
    LearningLocation.enterLesson('math', 'u3', 'l2');
    final own = FeedbackContext(
      subject: 'math',
      targetKind: FeedbackTargetKind.game,
      targetId: 'g',
      unit: 'mine',
      lesson: '9',
      sceneId: 's',
    );
    final c = LearningLocation.fill(own);
    expect([c.unit, c.lesson, c.sceneId], ['mine', '9', 's']);
    final other = LearningLocation.fill(_bare('physics'));
    expect([other.unit, other.lesson], [null, null]);
  });

  test('进入单元清掉课；进入别科清掉单元', () {
    LearningLocation.enterLesson('math', 'u3', 'l2');
    LearningLocation.enterUnit('math', 'u4');
    expect([LearningLocation.unit, LearningLocation.lesson], ['u4', null]);
    LearningLocation.enterSubject('chinese', edition: 'rj', volume: '7a');
    expect([LearningLocation.subject, LearningLocation.unit], ['chinese', null]);
    expect([LearningLocation.edition, LearningLocation.volume], ['rj', '7a']);
  });

  testWidgets('报告问题按钮点开后，提交内容带单元和课', (t) async {
    LearningLocation.enterLesson('math', 'u3', 'l2');
    final fake = FakeFeedbackClient();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FeedbackButton(
            role: FeedbackRole.student,
            client: fake,
            contextBuilder: () => FeedbackContext(
              subject: 'math',
              targetKind: FeedbackTargetKind.game,
              targetId: 'g1',
              sceneId: 'q1',
              elements: const [FeedbackElement('ans', '答案')],
            ),
          ),
        ),
      ),
    );
    await t.tap(find.byKey(const Key('feedbackButton')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('target:答案')));
    await t.tap(find.byKey(const Key('kind:答案不对')));
    await t.tap(find.byKey(const Key('expected:我不确定')));
    await t.pump();
    await t.tap(find.text('提交'));
    await t.pumpAndSettle();
    final j = fake.submitted.single.toJson();
    expect([j['unit'], j['lesson']], ['u3', 'l2']);
  });
}
