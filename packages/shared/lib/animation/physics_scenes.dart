/// 物理观测关的 Flame 模拟场景登记（S-46-a）。
///
/// 依据 决定 0023 第 1、4、5 条：场景只在 packages/shared 内实现与登记，
/// 物理学科经 [AnimationService] 与资源键调用，并保留 widget 回退。
library physics_scenes;

import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';

import 'animation.dart';
import 'flame_backend.dart';

/// 与 apps/physics 中 kObservationSimKey、kLensSimKey 的键值保持一致。
final AnimationKey kPhysicsObservationSimKey =
    AnimationKey('physics.ch01.observation_sim');
final AnimationKey kPhysicsLensSimKey =
    AnimationKey('physics.ch05.lens_image_sim');

/// 纯逻辑：匀速直线运动，到达终点后停止。
class UniformMotion {
  UniformMotion({required this.speed, required this.length});

  double speed;
  final double length;
  double position = 0;

  bool get finished => position >= length;

  void step(double dt) {
    if (finished) return;
    position = (position + speed * dt).clamp(0, length).toDouble();
  }
}

/// 第 1 章观测关：小车匀速前进。
class ObservationSimGame extends FlameGame {
  ObservationSimGame({double speed = 100, double length = 300})
      : motion = UniformMotion(speed: speed, length: length);

  final UniformMotion motion;
  late final RectangleComponent car;

  @override
  Future<void> onLoad() async {
    car = RectangleComponent(
      position: Vector2(0, 40),
      size: Vector2(40, 20),
      paint: Paint()..color = const Color(0xFFFFB31A),
    );
    await add(car);
  }

  @override
  void update(double dt) {
    super.update(dt);
    motion.step(dt);
    car.position.x = motion.position;
  }
}

/// 第 5 章透镜成像观测关：物体沿主轴匀速靠近透镜。
class LensSimGame extends FlameGame {
  LensSimGame({double speed = 40, double length = 200})
      : motion = UniformMotion(speed: speed, length: length);

  final UniformMotion motion;
  late final CircleComponent object;

  @override
  Future<void> onLoad() async {
    object = CircleComponent(
      radius: 10,
      position: Vector2(0, 40),
      paint: Paint()..color = const Color(0xFF4DA3FF),
    );
    await add(object);
  }

  @override
  void update(double dt) {
    super.update(dt);
    motion.step(dt);
    object.position.x = motion.position;
  }
}

/// 向 [backend] 登记全部物理观测关场景。
void registerPhysicsScenes(FlameAnimationBackend backend) {
  backend.registerScene(kPhysicsObservationSimKey, () => ObservationSimGame());
  backend.registerScene(kPhysicsLensSimKey, () => LensSimGame());
}
