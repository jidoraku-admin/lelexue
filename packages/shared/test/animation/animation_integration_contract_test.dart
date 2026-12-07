import 'package:flutter_test/flutter_test.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';

/// 各科接入契约（S-12-e）：学科只写资源键，经封装播放，引擎缺失时回退 widget。
void main() {
  const subjects = ['english', 'math', 'chinese', 'physics', 'chemistry'];

  test('五科资源键均合法，登记后可用并可播放', () {
    final s = DefaultAnimationService();
    for (final sub in subjects) {
      final key = AnimationKey('$sub.u1.sample');
      s.register(key, AnimationKind.oneShot);
      expect(s.isAvailable(key), isTrue, reason: sub);
      final h = s.create(key);
      final types = <AnimationEventType>[];
      h.listen((e) => types.add(e.type));
      h.play();
      expect(types, [AnimationEventType.started], reason: sub);
      h.dispose();
    }
  });

  test('向导四态经 stateMachine 切换', () {
    final s = DefaultAnimationService();
    final key = AnimationKey('chemistry.c0.lamp_guide');
    s.register(key, AnimationKind.stateMachine);
    final h = s.create(key)..play();
    expect(h.kind, AnimationKind.stateMachine);
    for (final st in ['idle', 'hint', 'cheer', 'wrong']) {
      h.setState(st);
    }
    expect(h.playState, AnimationPlayState.playing);
  });

  test('非法键被拒绝，学科不得写文件路径', () {
    for (final bad in ['Chemistry.c1', 'chemistry/c1/beaker.json', 'a..b', '']) {
      expect(() => AnimationKey(bad), throwsArgumentError, reason: bad);
    }
  });

  test('simulation 类型无引擎时回退并可创建', () {
    final s = DefaultAnimationService();
    final key = AnimationKey('physics.p1.sim');
    s.register(key, AnimationKind.simulation);
    expect(s.create(key).kind, AnimationKind.simulation);
  });
}
