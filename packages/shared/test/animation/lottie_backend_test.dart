import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart' show Lottie;
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';
import 'package:shared/animation/lottie_backend.dart';

class _Player implements LottiePlayer {
  final calls = <String>[];
  @override
  void play({required bool loop}) => calls.add('play:$loop');
  @override
  set paused(bool v) => calls.add('paused:$v');
  @override
  void stop() => calls.add('stop');
}

void main() {
  final key = AnimationKey('common.confetti');
  final other = AnimationKey('common.none');
  final asset = LottieAsset(builder: Lottie.asset('assets/confetti.json'));
  LottieAsset? resolver(AnimationKey k) => k == key ? asset : null;

  test('只支持已解析素材的一次性动画', () {
    final b = LottieBackend(resolver);
    expect(b.engine, AnimationEngine.lottie);
    expect(b.supports(key, AnimationKind.oneShot), isTrue);
    expect(b.supports(key, AnimationKind.stateMachine), isFalse);
    expect(b.supports(key, AnimationKind.simulation), isFalse);
    expect(b.supports(other, AnimationKind.oneShot), isFalse);
  });

  test('素材缺失时服务回退 widget', () {
    final svc = DefaultAnimationService(backends: [LottieBackend(resolver)]);
    svc.register(other, AnimationKind.oneShot);
    final h = svc.create(other);
    h.play();
    expect(h.playState, AnimationPlayState.playing);
  });

  test('播放、暂停、继续、释放控制播放器；绑定前开始的播放在绑定时补播', () {
    final d = LottieBackend(resolver).createDriver(key, AnimationKind.oneShot)
        as LottieDriver;
    d.start();
    final p = _Player();
    d.bind(p);
    expect(p.calls, ['play:false', 'paused:false']);
    d.pause();
    d.resume();
    d.dispose();
    expect(p.calls.skip(2), ['paused:true', 'paused:false', 'stop']);
    expect(d.player, isNull);
  });

  test('不支持 setState；完成时回调', () {
    final d = LottieDriver(asset);
    expect(() => d.setState('x'), throwsUnsupportedError);
    var done = false;
    d.onCompleted = () => done = true;
    d.complete();
    expect(done, isTrue);
  });

  test('经封装服务播放并收到 started 事件', () {
    final svc = DefaultAnimationService(backends: [LottieBackend(resolver)]);
    svc.register(key, AnimationKind.oneShot, preferred: AnimationEngine.lottie);
    final h = svc.create(key);
    final events = <AnimationEventType>[];
    h.listen((e) => events.add(e.type));
    h.play();
    expect(events, [AnimationEventType.started]);
  });
}
