import 'package:flutter_test/flutter_test.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';
import 'package:shared/animation/flame_backend.dart';
import 'package:shared/animation/physics_scenes.dart';

void main() {
  test('匀速运动逻辑：到终点停止', () {
    final m = UniformMotion(speed: 100, length: 250);
    m.step(1);
    expect(m.position, 100);
    m.step(5);
    expect(m.position, 250);
    expect(m.finished, isTrue);
    m.step(1);
    expect(m.position, 250);
  });

  test('登记后两个物理键均由 Flame 支持 simulation', () {
    final backend = FlameAnimationBackend();
    registerPhysicsScenes(backend);
    expect(
      backend.supports(kPhysicsObservationSimKey, AnimationKind.simulation),
      isTrue,
    );
    expect(
      backend.supports(kPhysicsLensSimKey, AnimationKind.simulation),
      isTrue,
    );
    expect(
      backend.supports(AnimationKey('physics.ch99.none'), AnimationKind.simulation),
      isFalse,
    );
  });

  test('经服务创建并播放观测关场景', () {
    final backend = FlameAnimationBackend();
    registerPhysicsScenes(backend);
    final service = DefaultAnimationService(backends: [backend]);
    service.register(kPhysicsObservationSimKey, AnimationKind.simulation);
    final h = service.create(kPhysicsObservationSimKey);
    h.play();
    expect(h.playState, AnimationPlayState.playing);
    h.dispose();
  });

  test('键值与物理学科一致', () {
    expect(kPhysicsObservationSimKey.value, 'physics.ch01.observation_sim');
    expect(kPhysicsLensSimKey.value, 'physics.ch05.lens_image_sim');
  });
}
