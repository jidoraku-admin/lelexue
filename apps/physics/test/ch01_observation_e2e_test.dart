import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/widgets.dart';
import 'support/settlement_expect.dart';
import 'package:lelexue_physics/ch01_observation.dart';
import 'package:lelexue_physics/ch01_observation_page.dart';
import 'package:lelexue_physics/ch01_observation_sim.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';

// PH-111-d：观测关端到端——真实数据文件 → 先预测 → 调档位 → 播放模拟 → 对照。
// 含 PoC 不通过（无引擎后端、键未登记）时的 widget 回退路径（决定 0023 第 4 条）。
void main() {
  final scenarios = parseObservationScenarios(
    File('assets/pep/g8a/data/ch01_observation.json').readAsStringSync(),
  );

  final ui = parseObservationUi(
    File('assets/pep/g8a/data/ch01_observation.json').readAsStringSync(),
  );

  Widget host(ObservationScenario s, AnimationService service) => MaterialApp(
    home: Ch01ObservationPage(scenario: s, ui: ui, animationService: service),
  );

  Future<void> run(
    WidgetTester tester,
    ObservationScenario s,
    SpeedTrend prediction,
    AnimationService service, {
    String? golden,
  }) async {
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(s, service));
    // 预测前：看不到调节与模拟，也不能对照。
    expect(find.byKey(const Key('obs-slider')), findsNothing);
    expect(find.byKey(const Key('obs-sim-play')), findsNothing);
    expect(find.byKey(const Key('obs-conclusion')), findsNothing);

    await tester.tap(find.byKey(Key('obs-predict-${prediction.name}')));
    await tester.pump();
    expect(find.byKey(const Key('obs-slider')), findsOneWidget);
    expect(find.byKey(const Key('obs-conclusion')), findsNothing);

    // 只看过一档不能对照。
    expect(
      tester.widget<LxButton>(find.byKey(const Key('obs-compare'))).onPressed,
      isNull,
    );

    // 播放首档模拟，播完显示全程（取自数据）。
    final first = s.trialAt(0);
    await tester.tap(find.byKey(const Key('obs-sim-play')));
    await tester.pump();
    await tester.pump(
      Duration(milliseconds: (first.timeS * 1000).round() + 500),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.textContaining('已走 ${first.distanceM.toStringAsFixed(1)} m'),
      findsOneWidget,
    );

    // 拖到末档：读数与模拟都换成末档数据，模拟回到起点。
    final last = s.trials.length - 1;
    final slider = tester.widget<Slider>(find.byKey(const Key('obs-slider')));
    slider.onChanged!(last.toDouble());
    await tester.pump();
    final t = s.trialAt(last);
    expect(find.textContaining('用时 ${t.timeS} s'), findsWidgets);
    expect(find.textContaining('已用时 0.0 s / ${t.timeS} s'), findsOneWidget);
    // 末档也要亲手放一次小车（PH-IN-163），之后才可对照。
    await tester.tap(find.byKey(const Key('obs-sim-play')));
    await tester.pump();

    // 看过两档后可对照，结论与判定一致。
    await tester.ensureVisible(find.byKey(const Key('obs-compare')));
    await tester.tap(find.byKey(const Key('obs-compare')));
    await tester.pump();
    final conclusion = tester
        .widget<Text>(find.byKey(const Key('obs-conclusion')))
        .data!;
    expect(conclusion, s.conclusion(prediction, ui));
    expect(conclusion.startsWith('预测正确'), s.isPredictionCorrect(prediction));
    // PH-IN-83：对照后能看到乐乐、星级、下一步。
    await tester.ensureVisible(find.byKey(const Key('ch1o-settlement')));
    expectSettlementShown();
    if (golden != null) {
      await expectLater(
        find.byKey(const Key('ch1o-settlement')),
        matchesGoldenFile(golden),
      );
    }
  }

  group('端到端（默认封装：键已登记、无引擎）', () {
    for (final s in scenarios) {
      for (final p in SpeedTrend.values) {
        testWidgets('${s.id} 预测${p.label(ui)}', (tester) async {
          await run(tester, s, p, buildPhysicsAnimationService());
        });
      }
    }
  });

  testWidgets('PH-IN-83 golden：第一章观测关对照后的结算页', (tester) async {
    final s = scenarios.first;
    await run(
      tester,
      s,
      s.correctTrend,
      buildPhysicsAnimationService(),
      golden: 'goldens/ph_in_83_ch01_observation_settlement.png',
    );
  });

  group('PoC 不通过：widget 回退', () {
    testWidgets('键未登记时流程仍完整走通', (tester) async {
      final service = DefaultAnimationService(backends: const []);
      expect(service.isAvailable(kObservationSimKey), isFalse);
      final s = scenarios.first;
      await run(tester, s, s.correctTrend, service);
      expect(find.textContaining('预测正确'), findsOneWidget);
    });

    testWidgets('系统减少动画：点播放直接到终点', (tester) async {
      tester.view.physicalSize = const Size(800, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final s = scenarios.first;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: host(s, buildPhysicsAnimationService()),
        ),
      );
      await tester.tap(find.byKey(Key('obs-predict-${s.correctTrend.name}')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('obs-sim-play')));
      await tester.pump();
      final t = s.trialAt(0);
      expect(
        find.textContaining('已用时 ${t.timeS.toStringAsFixed(1)} s'),
        findsOneWidget,
      );
    });
  });
}
