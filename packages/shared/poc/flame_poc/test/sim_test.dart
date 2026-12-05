import 'package:flame/game.dart';
import 'package:flame_poc/sim.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('匀速运动：位置 = 速度 × 时间，到终点停止', () {
    final m = UniformMotion(speed: 100, length: 300);
    m.step(1);
    expect(m.position, 100);
    m.speed = 50;
    m.step(2);
    expect(m.position, 200);
    m.step(10);
    expect(m.position, 300);
    expect(m.finished, isTrue);
  });

  test('Flame 游戏循环驱动小车位置', () async {
    final game = ObservationGame(speed: 100);
    game.onGameResize(Vector2(360, 120));
    await game.onLoad();
    game.update(1);
    expect(game.car.position.x, 100);
  });
}
