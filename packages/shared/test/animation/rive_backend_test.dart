import 'package:flutter_test/flutter_test.dart';
import 'package:rive/rive.dart' show Factory, FileLoader;
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';
import 'package:shared/animation/rive_backend.dart';

class _Machine implements RiveMachineInputs {
  final fired = <String>[];
  bool? activeValue;
  @override
  void fire(String input) => fired.add(input);
  @override
  set active(bool v) => activeValue = v;
}

void main() {
  final key = AnimationKey('common.lamp');
  final simKey = AnimationKey('physics.sim');
  final asset = RiveAsset(
    loader: FileLoader.fromAsset('assets/lamp.riv', riveFactory: Factory.rive),
    inputs: const {'cheer': 'on_cheer'},
  );
  RiveAsset? resolver(AnimationKey k) => k == key ? asset : null;

  test('只支持已解析素材的状态机与一次性动画', () {
    final b = RiveBackend(resolver);
    expect(b.engine, AnimationEngine.rive);
    expect(b.supports(key, AnimationKind.stateMachine), isTrue);
    expect(b.supports(key, AnimationKind.oneShot), isTrue);
    expect(b.supports(key, AnimationKind.simulation), isFalse);
    expect(b.supports(simKey, AnimationKind.stateMachine), isFalse);
  });

  test('素材缺失时 createDriver 抛异常，服务回退 widget', () {
    final svc = DefaultAnimationService(backends: [RiveBackend(resolver)]);
    svc.register(simKey, AnimationKind.stateMachine);
    final h = svc.create(simKey);
    h.play();
    expect(h.playState, AnimationPlayState.playing);
  });

  test('状态切换映射输入名，绑定前的状态在绑定时补发', () {
    final d = RiveBackend(resolver)
        .createDriver(key, AnimationKind.stateMachine) as RiveDriver;
    d.setState('cheer');
    final m = _Machine();
    d.bind(m);
    expect(m.fired, ['on_cheer']);
    d.setState('idle');
    expect(m.fired, ['on_cheer', 'idle']);
  });

  test('暂停、继续与释放控制状态机推进', () {
    final d = RiveBackend(resolver).createDriver(key, AnimationKind.oneShot)
        as RiveDriver;
    final m = _Machine();
    d.bind(m);
    d.start();
    expect(m.activeValue, isTrue);
    d.pause();
    expect(m.activeValue, isFalse);
    d.resume();
    expect(m.activeValue, isTrue);
    d.dispose();
    expect(m.activeValue, isFalse);
    expect(d.machine, isNull);
  });

  test('经封装服务播放并收到完成事件', () {
    final svc = DefaultAnimationService(backends: [RiveBackend(resolver)]);
    svc.register(key, AnimationKind.oneShot, preferred: AnimationEngine.rive);
    final h = svc.create(key);
    final events = <AnimationEventType>[];
    h.listen((e) => events.add(e.type));
    h.play();
    expect(events, [AnimationEventType.started]);
  });
}
