import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch01_observation.dart';
import 'package:lelexue_physics/ch01_observation_page.dart';
import 'package:lelexue_physics/ch01_observation_sim.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';

// 测试夹具，非题库数据。
final _scenario = ObservationScenario(
  id: 'fx',
  prompt: 'p',
  conditionLabel: '斜面坡度',
  trials: const [
    ObservationTrial(level: 1, distanceM: 1.0, timeS: 4.0),
    ObservationTrial(level: 2, distanceM: 1.0, timeS: 2.0),
  ],
);

void main() {
  test('模拟按所选档位的用时跑完全程，高档位更快', () {
    final c = ObservationSimController(scenario: _scenario);
    c.play();
    c.step(2.0);
    expect(c.progress, closeTo(0.5, 1e-9));
    expect(c.finished, isFalse);
    c.step(5.0);
    expect(c.finished, isTrue);
    expect(c.running, isFalse);
    expect(c.progress, 1.0);

    c.setLevel(1);
    expect(c.progress, 0);
    c.play();
    c.step(2.0);
    expect(c.finished, isTrue);
    expect(() => c.setLevel(2), throwsRangeError);
    c.dispose();
  });

  test('服务未登记该键时回退为纯 widget；登记后经封装创建句柄', () {
    final svc = DefaultAnimationService();
    final plain = ObservationSimController(scenario: _scenario, service: svc);
    expect(plain.usesAnimationService, isFalse);
    svc.register(kObservationSimKey, AnimationKind.simulation);
    final wrapped = ObservationSimController(scenario: _scenario, service: svc);
    expect(wrapped.usesAnimationService, isTrue);
    wrapped.play();
    wrapped.dispose();
    plain.dispose();
  });

  testWidgets('页面：预测后可播放模拟并显示用时', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: Ch01ObservationPage(scenario: _scenario)),
    );
    await tester.tap(find.byKey(const Key('obs-predict-faster')));
    await tester.pump();
    expect(find.byKey(const Key('obs-sim-readout')), findsOneWidget);
    await tester.tap(find.byKey(const Key('obs-sim-play')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('已用时 4.0 s / 4.0 s'), findsOneWidget);
  });
}
