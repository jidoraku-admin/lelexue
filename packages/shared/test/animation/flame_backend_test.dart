import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';
import 'package:shared/animation/flame_backend.dart';

void main() {
  final key = AnimationKey('physics.p1.observe_sim');

  test('simulation 经 Flame 后端播放、暂停、继续', () {
    final backend = FlameAnimationBackend();
    backend.registerScene(key, () => FlameGame());
    final service = DefaultAnimationService(backends: [backend]);
    service.register(key, AnimationKind.simulation);
    final h = service.create(key);
    final events = <AnimationEventType>[];
    h.listen((e) => events.add(e.type));
    h.play();
    expect(h.playState, AnimationPlayState.playing);
    h.pause();
    expect(h.playState, AnimationPlayState.paused);
    h.resume();
    expect(h.playState, AnimationPlayState.playing);
    h.dispose();
    expect(events, [
      AnimationEventType.started,
      AnimationEventType.paused,
      AnimationEventType.resumed,
    ]);
  });

  test('场景创建失败时回退 widget', () {
    final backend = FlameAnimationBackend();
    backend.registerScene(key, () => throw StateError('load failed'));
    final service = DefaultAnimationService(backends: [backend]);
    service.register(key, AnimationKind.simulation);
    final h = service.create(key);
    h.play();
    expect(h.playState, AnimationPlayState.playing);
  });

  test('只支持 simulation 且已登记场景的键', () {
    final backend = FlameAnimationBackend();
    backend.registerScene(key, () => FlameGame());
    expect(backend.supports(key, AnimationKind.simulation), isTrue);
    expect(backend.supports(key, AnimationKind.oneShot), isFalse);
    expect(backend.supports(AnimationKey('a.b'), AnimationKind.simulation),
        isFalse);
    expect(backend.engine, AnimationEngine.flame);
  });

  test('simulation 不支持 setState', () {
    final d = FlameAnimationDriver(FlameGame());
    expect(() => d.setState('x'), throwsUnsupportedError);
  });
}
