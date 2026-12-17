import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch01_observation.dart';
import 'package:lelexue_physics/ch01_observation_sim.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/flame_backend.dart';
import 'package:shared/animation/physics_scenes.dart';

// 测试夹具（仅用于测试）。
const _trial = ObservationTrial(level: 2, distanceM: 1.0, timeS: 2.0);

void main() {
  group('模拟模型', () {
    test('位置 = 进度 × 路程，用时到即停', () {
      final m = ObservationSimModel(_trial);
      m.step(1.0);
      expect(m.progress, closeTo(0.5, 1e-12));
      expect(m.positionM, closeTo(0.5, 1e-12));
      expect(m.finished, isFalse);
      m.step(5.0);
      expect(m.finished, isTrue);
      expect(m.elapsedS, 2.0);
      expect(m.positionM, 1.0);
      m.reset();
      expect(m.positionM, 0);
    });
  });

  group('封装接入', () {
    test('无引擎后端时键仍可用并回退 widget', () {
      final s = buildPhysicsAnimationService();
      expect(s.isAvailable(kObservationSimKey), isTrue);
      final h = s.create(kObservationSimKey);
      expect(h.kind, AnimationKind.simulation);
      h.play();
      expect(h.playState, AnimationPlayState.playing);
      h.dispose();
    });
  });

  group('共通登记的 Flame 场景（S-46-a）', () {
    test('资源键与共通登记一致，传入 Flame 后端后可创建并播放', () {
      expect(kObservationSimKey.value, kPhysicsObservationSimKey.value);
      final backend = FlameAnimationBackend();
      registerPhysicsScenes(backend);
      expect(backend.supports(kObservationSimKey, AnimationKind.simulation),
          isTrue);
      final s = buildPhysicsAnimationService(backends: [backend]);
      final h = s.create(kObservationSimKey);
      h.play();
      expect(h.playState, AnimationPlayState.playing);
      h.dispose();
    });

    test('后端未登记场景时仍回退 widget', () {
      final s = buildPhysicsAnimationService(backends: [FlameAnimationBackend()]);
      final h = s.create(kObservationSimKey);
      h.play();
      expect(h.playState, AnimationPlayState.playing);
      h.dispose();
    });
  });

  group('模拟视图', () {
    Widget host({bool reduce = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: Scaffold(
          body: ObservationSimView(
            trial: _trial,
            service: buildPhysicsAnimationService(),
            ui: const {
              'simPlay': '播放模拟',
              'simReadoutTemplate':
                  '已用时 {elapsed} s / {time} s，已走 {position} m / {distance} m',
            },
          ),
        ),
      ),
    );

    testWidgets('点播放后小车前进，播完显示全程', (tester) async {
      await tester.pumpWidget(host());
      expect(find.textContaining('已用时 0.0 s'), findsOneWidget);
      await tester.tap(find.byKey(const Key('obs-sim-play')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 3));
      expect(find.textContaining('已用时 2.0 s / 2.0 s'), findsOneWidget);
      expect(find.textContaining('已走 1.0 m / 1.0 m'), findsOneWidget);
    });

    testWidgets('系统减少动画时直接显示终点', (tester) async {
      await tester.pumpWidget(host(reduce: true));
      await tester.tap(find.byKey(const Key('obs-sim-play')));
      await tester.pump();
      expect(find.textContaining('已走 1.0 m / 1.0 m'), findsOneWidget);
    });
  });
}
