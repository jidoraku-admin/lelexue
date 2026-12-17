import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_chemistry/slices/u1_safety/heat_tube_animation.dart';

void main() {
  test('分镜共 7 个，总时长 54 秒，落在 30–60 秒内', () {
    expect(heatTubeScenes.length, 7);
    final total = heatTubeScenes.fold<int>(0, (a, s) => a + s.seconds);
    expect(total, 54);
  });

  testWidgets('安全提示条常驻、可跳过与重看', (tester) async {
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HeatTubeAnimation(onFinished: () => finished = true),
        ),
      ),
    );
    expect(find.byKey(const Key('heat-tube-safety')), findsOneWidget);
    await tester.tap(find.byKey(const Key('heat-tube-next')));
    await tester.pump();
    expect(find.textContaining('三分之一'), findsWidgets);
    expect(find.byKey(const Key('heat-tube-safety')), findsOneWidget);
    await tester.tap(find.byKey(const Key('heat-tube-skip')));
    await tester.pump();
    expect(finished, isTrue);
    expect(find.textContaining('液体够三分之一了吗'), findsOneWidget);
    await tester.tap(find.byKey(const Key('heat-tube-replay')));
    await tester.pump();
    expect(find.textContaining('先记住四件事'), findsOneWidget);
  });

  testWidgets('经封装按资源键播放，退出时释放', (tester) async {
    final service = buildHeatTubeAnimationService();
    expect(service.isAvailable(heatTubeKey), isTrue);
    expect(heatTubeKey.value, 'chemistry.rj.g9a.c1.heat_tube');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: HeatTubeAnimation(service: service)),
      ),
    );
    expect(find.textContaining('先记住四件事'), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
  });
}
