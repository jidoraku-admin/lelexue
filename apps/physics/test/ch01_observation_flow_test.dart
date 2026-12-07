import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch01_observation.dart';
import 'package:lelexue_physics/ch01_observation_page.dart';
import 'package:lelexue_physics/ch01_observation_sim.dart';
import 'package:material_ui/material_ui.dart';

// PH-111-d：观测关端到端接入测试。用正式数据文件（PH-111-c）走完
// 「先预测 → 调节并播放模拟 → 对照」，并覆盖 PoC 不通过时的 widget 回退路径（决定 0023 第 4 条）。
void main() {
  final scenarios = parseObservationScenarios(
    File('assets/data/ch01_observation.json').readAsStringSync(),
  );

  // 默认服务不带引擎后端，即 PoC 未通过时的 widget 回退路径。
  Widget host(ObservationScenario s) => MaterialApp(
    home: Ch01ObservationPage(
      key: UniqueKey(),
      scenario: s,
      animationService: buildPhysicsAnimationService(),
    ),
  );

  for (final s in scenarios) {
    testWidgets('${s.id}：预测对与错都走完整流程，并有模拟', (tester) async {
      for (final p in SpeedTrend.values) {
        await tester.pumpWidget(host(s));
        expect(find.byKey(const Key('obs-slider')), findsNothing);
        expect(find.byKey(const Key('obs-sim-play')), findsNothing);
        expect(find.byKey(const Key('obs-compare')), findsNothing);

        await tester.tap(find.byKey(Key('obs-predict-${p.name}')));
        await tester.pump();
        expect(find.byKey(const Key('obs-sim-track')), findsOneWidget);

        var btn = tester.widget<ElevatedButton>(
          find.byKey(const Key('obs-compare')),
        );
        expect(btn.onPressed, isNull);

        final first = s.trialAt(0);
        await tester.tap(find.byKey(const Key('obs-sim-play')));
        await tester.pump();
        await tester.pump(Duration(milliseconds: (first.timeS * 1000).ceil()));
        await tester.pump(const Duration(seconds: 1));
        expect(
          find.textContaining('已走 ${first.distanceM} m / ${first.distanceM} m'),
          findsOneWidget,
        );

        final last = s.trials.length - 1;
        tester.widget<Slider>(find.byKey(const Key('obs-slider'))).onChanged!(
          last.toDouble(),
        );
        await tester.pump();
        final t = s.trialAt(last);
        expect(
          find.textContaining(
            '用时 ${t.timeS} s，平均速度 ${t.speedMps.toStringAsFixed(2)} m/s',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('已用时 0.0 s'), findsOneWidget);

        btn = tester.widget<ElevatedButton>(
          find.byKey(const Key('obs-compare')),
        );
        expect(btn.onPressed, isNotNull);
        await tester.tap(find.byKey(const Key('obs-compare')));
        await tester.pump();

        final ok = s.isPredictionCorrect(p);
        expect(
          find.textContaining(ok ? '预测正确' : '预测与观测不一致'),
          findsOneWidget,
          reason: '${s.id} 预测 ${p.name}',
        );
        expect(
          tester.widget<Slider>(find.byKey(const Key('obs-slider'))).onChanged,
          isNull,
        );
      }
    });
  }

  testWidgets('回退路径：无引擎后端时模拟仍可播放，不抛异常', (tester) async {
    final s = scenarios.first;
    expect(
      buildPhysicsAnimationService().isAvailable(kObservationSimKey),
      isTrue,
    );
    await tester.pumpWidget(host(s));
    await tester.tap(find.byKey(Key('obs-predict-${s.correctTrend.name}')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('obs-sim-play')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('系统减少动画时，整条流程仍可完成', (tester) async {
    final s = scenarios.first;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Ch01ObservationPage(
            scenario: s,
            animationService: buildPhysicsAnimationService(),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(Key('obs-predict-${s.correctTrend.name}')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('obs-sim-play')));
    await tester.pump();
    final t = s.trialAt(0);
    expect(
      find.textContaining('已走 ${t.distanceM} m / ${t.distanceM} m'),
      findsOneWidget,
    );
    tester.widget<Slider>(find.byKey(const Key('obs-slider'))).onChanged!(1);
    await tester.pump();
    await tester.tap(find.byKey(const Key('obs-compare')));
    await tester.pump();
    expect(find.textContaining('预测正确'), findsOneWidget);
  });
}
