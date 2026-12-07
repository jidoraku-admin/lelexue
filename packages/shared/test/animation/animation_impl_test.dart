import 'package:flutter_test/flutter_test.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';

class _FakeDriver extends AnimationDriver {
  _FakeDriver({this.failStart = false});
  final bool failStart;
  final calls = <String>[];
  @override
  void start() {
    if (failStart) throw StateError('boom');
    calls.add('start');
  }

  @override
  void pause() => calls.add('pause');
  @override
  void resume() => calls.add('resume');
  @override
  void setState(String state) => calls.add('state:$state');
  @override
  void dispose() => calls.add('dispose');
}

class _FakeBackend extends AnimationBackend {
  _FakeBackend(this.engine, {this.loadFails = false, this.driver});
  @override
  final AnimationEngine engine;
  final bool loadFails;
  final _FakeDriver? driver;
  @override
  bool supports(AnimationKey key, AnimationKind kind) => true;
  @override
  AnimationDriver createDriver(AnimationKey key, AnimationKind kind) {
    if (loadFails) throw StateError('load failed');
    return driver ?? _FakeDriver();
  }
}

void main() {
  final key = AnimationKey('english.b7.star');

  test('未登记键抛 ArgumentError，isAvailable 为 false', () {
    final s = DefaultAnimationService();
    expect(s.isAvailable(key), isFalse);
    expect(() => s.create(key), throwsArgumentError);
  });

  test('无后端时回退 widget，播放与事件', () {
    final s = DefaultAnimationService()..register(key, AnimationKind.oneShot);
    final h = s.create(key);
    final types = <AnimationEventType>[];
    h.listen((e) => types.add(e.type));
    h.play();
    h.pause();
    h.resume();
    expect(h.playState, AnimationPlayState.playing);
    expect(types, [
      AnimationEventType.started,
      AnimationEventType.paused,
      AnimationEventType.resumed,
    ]);
  });

  test('引擎加载失败回退 widget', () {
    final s = DefaultAnimationService(
        backends: [_FakeBackend(AnimationEngine.lottie, loadFails: true)])
      ..register(key, AnimationKind.oneShot);
    final h = s.create(key)..play();
    expect(h.playState, AnimationPlayState.playing);
  });

  test('preferred 选择指定引擎', () {
    final d = _FakeDriver();
    final s = DefaultAnimationService(backends: [
      _FakeBackend(AnimationEngine.flame),
      _FakeBackend(AnimationEngine.rive, driver: d),
    ])
      ..register(key, AnimationKind.stateMachine,
          preferred: AnimationEngine.rive);
    final h = s.create(key)..play();
    h.setState('cheer');
    expect(d.calls, ['start', 'state:cheer']);
  });

  test('启动失败发 failed 事件', () {
    final s = DefaultAnimationService(backends: [
      _FakeBackend(AnimationEngine.lottie, driver: _FakeDriver(failStart: true))
    ])
      ..register(key, AnimationKind.oneShot);
    final h = s.create(key);
    AnimationEvent? last;
    h.listen((e) => last = e);
    h.play();
    expect(h.playState, AnimationPlayState.failed);
    expect(last!.type, AnimationEventType.failed);
    expect(last!.error, contains('boom'));
  });

  test('非状态机 setState 抛 UnsupportedError；dispose 后无回调', () {
    final s = DefaultAnimationService()..register(key, AnimationKind.oneShot);
    final h = s.create(key);
    expect(() => h.setState('x'), throwsUnsupportedError);
    var n = 0;
    h.listen((_) => n++);
    h.dispose();
    h.play();
    expect(n, 0);
  });

  test('自然播完发 completed', () {
    final d = _FakeDriver();
    final s = DefaultAnimationService(
        backends: [_FakeBackend(AnimationEngine.lottie, driver: d)])
      ..register(key, AnimationKind.oneShot);
    final h = s.create(key);
    final types = <AnimationEventType>[];
    h.listen((e) => types.add(e.type));
    h.play();
    d.onCompleted!();
    expect(h.playState, AnimationPlayState.completed);
    expect(types.last, AnimationEventType.completed);
  });
}
