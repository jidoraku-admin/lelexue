/// Lottie 适配器（S-12-i）。
///
/// 依据 决定 0023 第 3、4 条：Lottie 用于一次性特效（庆祝、升级、徽章），
/// 经 [AnimationBackend] 接入封装，学科不直接依赖 lottie 包。
/// 素材由 [LottieAssetResolver] 按资源键解析；解析不到时抛异常，
/// 封装会回退到 widget 实现（S-12-b）。
/// 渲染层通过 [LottieDriver.bind] 绑定播放控制，并在播完时调用 [LottieDriver.complete]。
library lottie_backend;

import 'package:lottie/lottie.dart' show LottieBuilder;

import 'animation.dart';
import 'animation_impl.dart';

/// 资源键对应的 Lottie 素材描述。
class LottieAsset {
  const LottieAsset({required this.builder, this.loop = false});

  /// 渲染层使用的构建器（`Lottie.asset(...)` 等，由接入方创建）。
  final LottieBuilder builder;

  /// 是否循环；一次性特效为 false。
  final bool loop;
}

/// 按资源键解析 Lottie 素材；未登记返回 null。
typedef LottieAssetResolver = LottieAsset? Function(AnimationKey key);

/// 播放控制的最小抽象，由渲染层绑定到 AnimationController；测试可用假实现。
abstract class LottiePlayer {
  /// 从头开始播放。
  void play({required bool loop});

  /// 暂停 / 继续推进。
  set paused(bool value);

  /// 停止并复位。
  void stop();
}

/// Lottie 驱动：把封装的播放、暂停转为播放控制。
class LottieDriver extends AnimationDriver {
  LottieDriver(this.asset);

  final LottieAsset asset;
  LottiePlayer? _player;
  bool _started = false;
  bool _paused = false;

  LottiePlayer? get player => _player;

  /// 渲染层加载完成后绑定；若已开始播放则立即补播。
  void bind(LottiePlayer player) {
    _player = player;
    if (_started) {
      player.play(loop: asset.loop);
      player.paused = _paused;
    }
  }

  @override
  void start() {
    _started = true;
    _paused = false;
    _player?.play(loop: asset.loop);
  }

  @override
  void pause() {
    _paused = true;
    _player?.paused = true;
  }

  @override
  void resume() {
    if (!_started) return;
    _paused = false;
    _player?.paused = false;
  }

  /// Lottie 没有状态机；状态机动画交给 Rive。
  @override
  void setState(String state) {
    throw UnsupportedError('lottie has no state machine');
  }

  /// 渲染层在一次性动画播完时调用。
  void complete() {
    _started = false;
    onCompleted?.call();
  }

  @override
  void dispose() {
    _player?.stop();
    _player = null;
    _started = false;
  }
}

/// Lottie 后端：只支持一次性特效，状态机交给 Rive，模拟交给 Flame。
class LottieBackend extends AnimationBackend {
  LottieBackend(this.resolver);

  final LottieAssetResolver resolver;

  @override
  AnimationEngine get engine => AnimationEngine.lottie;

  @override
  bool supports(AnimationKey key, AnimationKind kind) =>
      kind == AnimationKind.oneShot && resolver(key) != null;

  @override
  AnimationDriver createDriver(AnimationKey key, AnimationKind kind) {
    final asset = resolver(key);
    if (kind != AnimationKind.oneShot || asset == null) {
      throw StateError('lottie asset not found: ${key.value}');
    }
    return LottieDriver(asset);
  }
}
