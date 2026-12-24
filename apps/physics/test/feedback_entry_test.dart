import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/feedback_entry.dart';
import 'package:lelexue_physics/p2_speed_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart';

import 'support/ch01_fixture.dart';

// PH-IN-80：报告问题入口挂在玩法页顶栏；位置信息正确，提交带本科模板项。
void main() {
  testWidgets('P2 玩法页有入口，不挡作答区，提交带玩法 id 与位置', (tester) async {
    final fake = FakeFeedbackClient();
    physicsFeedbackClient = fake;
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: P2SpeedPage(questions: p2SpeedQuestions, texts: ch01.p2Texts),
      ),
    );
    expect(find.byKey(const Key('feedbackButton')), findsOneWidget);
    expect(find.byKey(const Key('p2-answer')), findsOneWidget);

    await tester.tap(find.byKey(const Key('feedbackButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('target:单位')));
    await tester.tap(find.byKey(const Key('kind:答案不对')));
    await tester.tap(find.byKey(const Key('expected:我不确定')));
    await tester.pump();
    await tester.tap(find.text('提交'));
    await tester.pumpAndSettle();

    expect(fake.submitted, hasLength(1));
    final s = fake.submitted.single;
    expect(s.context.subject, 'physics');
    expect(s.context.targetId, 'p2_speed');
    expect(s.context.targetKind, FeedbackTargetKind.game);
    expect(s.context.hasPosition, isTrue);
    expect(s.wrongTarget, 'unit');
  });

  test('本科模板：实验步骤与单位', () {
    expect(physicsFeedbackTemplates.commonErrors.map((e) => e.id), [
      'step',
      'unit',
    ]);
  });
}
