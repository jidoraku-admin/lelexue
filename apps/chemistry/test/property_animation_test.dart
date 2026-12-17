import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_chemistry/slices/u1_drop_select/property_animation.dart';

void main() {
  test('分镜共 7 个，总时长 54 秒，落在 30–60 秒内', () {
    expect(propertyScenes.length, 7);
    final total = propertyScenes.fold<int>(0, (a, s) => a + s.seconds);
    expect(total, 54);
  });

  testWidgets('逐步播放、可燃性分镜带安全提示、可跳过与重看', (tester) async {
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PropertyAnimation(onFinished: () => finished = true),
        ),
      ),
    );
    expect(find.byKey(const Key('property-safety')), findsNothing);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byKey(const Key('property-next')));
      await tester.pump();
    }
    expect(find.byKey(const Key('property-safety')), findsOneWidget);
    await tester.tap(find.byKey(const Key('property-skip')));
    await tester.pump();
    expect(finished, isTrue);
    expect(find.textContaining('变一变才知道'), findsOneWidget);
    await tester.tap(find.byKey(const Key('property-replay')));
    await tester.pump();
    expect(find.textContaining('分成两类'), findsOneWidget);
  });

  testWidgets('经封装按资源键播放，退出时释放', (tester) async {
    final service = buildPropertyAnimationService();
    expect(service.isAvailable(propertyKey), isTrue);
    expect(propertyKey.value, 'chemistry.rj.g9a.c1.property');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PropertyAnimation(service: service)),
      ),
    );
    expect(find.textContaining('分成两类'), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
  });
}
