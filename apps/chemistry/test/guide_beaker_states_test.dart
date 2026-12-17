import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_chemistry/slices/u1_safety/guide_beaker_states.dart';

void main() {
  test('优先级：wrong 打断 hint，hint 不打断 cheer，完成后回 idle', () {
    final m = GuideStateMachine();
    expect(m.send(GuideInput.tap, 0), GuideState.hint);
    expect(m.send(GuideInput.answerWrong, 100), GuideState.wrong);
    expect(m.send(GuideInput.tap, 5000), GuideState.wrong); // wrong 期间不弹 hint
    m.finish(6000);
    expect(m.state, GuideState.idle);
    expect(m.send(GuideInput.answerCorrect, 7000), GuideState.cheer);
    m.send(GuideInput.idleTimeout, 7100);
    expect(m.state, GuideState.cheer);
    expect(m.queued, GuideState.hint);
    m.finish(10000);
    expect(m.state, GuideState.hint);
  });

  test('同一状态 2 秒内不重复触发', () {
    final m = GuideStateMachine();
    m.send(GuideInput.answerCorrect, 0);
    m.finish(100);
    expect(m.send(GuideInput.answerCorrect, 1000), GuideState.idle);
    expect(m.send(GuideInput.answerCorrect, 2100), GuideState.cheer);
  });

  testWidgets('四个状态可独立预览，热源提示带安全条', (tester) async {
    for (final s in GuideState.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: GuideBeaker(state: s, heat: true)),
        ),
      );
      expect(find.byKey(const Key('guide-beaker')), findsOneWidget);
    }
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: GuideBeaker(state: GuideState.hint, heat: true)),
      ),
    );
    expect(find.byKey(const Key('guide-safety')), findsOneWidget);
    expect(find.textContaining('不直视强光'), findsOneWidget);
  });

  testWidgets('状态变化经封装同步，退出时释放', (tester) async {
    final service = buildGuideBeakerAnimationService();
    expect(service.isAvailable(guideBeakerKey), isTrue);
    expect(guideBeakerKey.value, 'chemistry.rj.g9a.c1.guide_beaker');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GuideBeaker(state: GuideState.idle, service: service),
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GuideBeaker(state: GuideState.cheer, service: service),
        ),
      ),
    );
    expect(find.byKey(const Key('guide-stars')), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
  });
}
