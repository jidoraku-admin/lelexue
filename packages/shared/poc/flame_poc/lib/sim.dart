import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';

/// 纯逻辑：匀速直线运动，位置 = 速度 × 时间，到达终点后停止。
class UniformMotion {
  UniformMotion({required this.speed, required this.length});

  /// 速度（单位/秒），可在运行中调节。
  double speed;
  final double length;
  double position = 0;

  bool get finished => position >= length;

  void step(double dt) {
    if (finished) return;
    position = (position + speed * dt).clamp(0, length).toDouble();
  }
}

/// Flame 游戏循环承载的观测关模拟。
class ObservationGame extends FlameGame {
  ObservationGame({double speed = 100, this.length = 300})
      : motion = UniformMotion(speed: speed, length: length);

  final UniformMotion motion;
  final double length;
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
