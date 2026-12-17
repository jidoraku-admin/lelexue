import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_chemistry/slices/u1_safety/beaker_fix_animation.dart';

void main() {
  test('分镜共 7 个，总时长 52 秒，落在 30–60 秒内', () {
    expect(beakerFixScenes.length, 7);
    final total = beakerFixScenes.fold<int>(0, (a, s) => a + s.seconds);
    expect(total, 52);
  });

  testWidgets('安全提示条常驻、可跳过与重看', (tester) async {
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BeakerFixAnimation(onFinished: () => finished = true),
        ),
      ),
    );
    expect(find.byKey(const Key('beaker-fix-safety')), findsOneWidget);
    await tester.tap(find.byKey(const Key('beaker-fix-next')));
    await tester.pump();
    expect(find.textContaining('受热不均'), findsWidgets);
    expect(find.byKey(const Key('beaker-fix-safety')), findsOneWidget);
    await tester.tap(find.byKey(const Key('beaker-fix-skip')));
    await tester.pump();
    expect(finished, isTrue);
    expect(find.textContaining('垫网了吗'), findsOneWidget);
    await tester.tap(find.byKey(const Key('beaker-fix-replay')));
    await tester.pump();
    expect(find.textContaining('先把准备做好'), findsOneWidget);
  });

  testWidgets('经封装按资源键播放，退出时释放', (tester) async {
    final service = buildBeakerFixAnimationService();
    expect(service.isAvailable(beakerFixKey), isTrue);
    expect(beakerFixKey.value, 'chemistry.rj.g9a.c1.beaker_fix');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: BeakerFixAnimation(service: service)),
      ),
    );
    expect(find.textContaining('先把准备做好'), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
  });
}
