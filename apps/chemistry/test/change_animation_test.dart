import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_chemistry/slices/u1_drop_select/change_animation.dart';

void main() {
  test('分镜共 7 个，总时长 52 秒，落在 30–60 秒内', () {
    expect(changeScenes.length, 7);
    final total = changeScenes.fold<int>(0, (a, s) => a + s.seconds);
    expect(total, 52);
  });

  testWidgets('逐步播放、蜡烛分镜带安全提示、可跳过与重看', (tester) async {
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChangeAnimation(onFinished: () => finished = true),
        ),
      ),
    );
    expect(find.byKey(const Key('change-safety')), findsNothing);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const Key('change-next')));
      await tester.pump();
    }
    expect(find.byKey(const Key('change-safety')), findsOneWidget);
    await tester.tap(find.byKey(const Key('change-skip')));
    await tester.pump();
    expect(finished, isTrue);
    expect(find.textContaining('先问问'), findsOneWidget);
    await tester.tap(find.byKey(const Key('change-replay')));
    await tester.pump();
    expect(find.textContaining('变化分两类'), findsOneWidget);
  });

  testWidgets('经封装按资源键播放，退出时释放', (tester) async {
    final service = buildChangeAnimationService();
    expect(service.isAvailable(changeKey), isTrue);
    expect(changeKey.value, 'chemistry.rj.g9a.c1.change');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ChangeAnimation(service: service)),
      ),
    );
    expect(find.textContaining('变化分两类'), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
  });
}
