import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_chemistry/slices/u1_match/instrument_use_animation.dart';

void main() {
  test('分镜共 8 个，总时长 54 秒，落在 30–60 秒内', () {
    expect(instrumentUseScenes.length, 8);
    final total = instrumentUseScenes.fold<int>(0, (a, s) => a + s.seconds);
    expect(total, 54);
  });

  testWidgets('逐步播放、酒精灯分镜带安全提示、可跳过与重看', (tester) async {
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InstrumentUseAnimation(onFinished: () => finished = true),
        ),
      ),
    );
    expect(find.byKey(const Key('instrument-use-safety')), findsNothing);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const Key('instrument-use-next')));
      await tester.pump();
    }
    expect(find.byKey(const Key('instrument-use-safety')), findsOneWidget);
    await tester.tap(find.byKey(const Key('instrument-use-skip')));
    await tester.pump();
    expect(finished, isTrue);
    expect(find.textContaining('配对时就不会选错'), findsOneWidget);
    await tester.tap(find.byKey(const Key('instrument-use-replay')));
    await tester.pump();
    expect(find.textContaining('六位帮手'), findsOneWidget);
  });

  testWidgets('经封装按资源键播放，退出时释放', (tester) async {
    final service = buildChemistryAnimationService();
    expect(service.isAvailable(instrumentUseKey), isTrue);
    expect(instrumentUseKey.value, 'chemistry.rj.g9a.c1.instrument_use');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: InstrumentUseAnimation(service: service)),
      ),
    );
    expect(find.textContaining('六位帮手'), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
  });
}
