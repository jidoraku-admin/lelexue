/// 动画封装实现（S-12-b）。
///
/// 依据 决定 0023 第 4、5 条与 S-12-a 接口：学科只依赖 [AnimationService]，
/// 引擎（Flame、Rive、Lottie）经 [AnimationBackend] 适配器接入；
/// 没有可用适配器或适配器加载失败时，回退到 widget 实现（[WidgetFallbackBackend]）。
/// 本文件不依赖任何引擎包；引擎适配器在引擎包接入后各自实现 [AnimationBackend]。
library animation_impl;

import 'animation.dart';

/// 引擎名，仅用于登记与诊断，不暴露给学科。
enum AnimationEngine { flame, rive, lottie, widget }

/// 后端驱动：由适配器实现，负责真实播放。
abstract class AnimationDriver {
  /// 开始或从头播放；失败时抛异常，由封装转为 failed 事件。
  void start();
  void pause();
  void resume();
  void setState(String state);
  void dispose();

  /// 驱动自然播完时调用（一次性动画）。
  void Function()? onCompleted;
}

/// 后端适配器：一个引擎对应一个。
abstract class AnimationBackend {
  AnimationEngine get engine;
  bool supports(AnimationKey key, AnimationKind kind);

  /// 创建驱动，加载失败时抛异常，封装会改用下一个后端，最后回退 widget。
  AnimationDriver createDriver(AnimationKey key, AnimationKind kind);
}

/// widget 回退驱动：不渲染引擎，仅保持状态，供 widget 层读取。
class WidgetFallbackDriver extends AnimationDriver {
  String? currentState;
  bool running = false;

  @override
  void start() => running = true;
  @override
  void pause() => running = false;
  @override
  void resume() => running = true;
  @override
  void setState(String state) => currentState = state;
  @override
  void dispose() => running = false;

  /// 供 widget 层在静态帧或简单补间结束后调用。
  void finish() {
    running = false;
    onCompleted?.call();
  }
}

/// widget 回退后端：支持所有已登记的键与类型。
class WidgetFallbackBackend extends AnimationBackend {
  @override
  AnimationEngine get engine => AnimationEngine.widget;
  @override
  bool supports(AnimationKey key, AnimationKind kind) => true;
  @override
  AnimationDriver createDriver(AnimationKey key, AnimationKind kind) =>
      WidgetFallbackDriver();
}

class _Registration {
  _Registration(this.kind, this.preferred);
  final AnimationKind kind;
  final AnimationEngine? preferred;
}

/// 默认动画服务：按键登记 -> 选后端 -> 失败回退。
class DefaultAnimationService implements AnimationService {
  DefaultAnimationService({
    List<AnimationBackend> backends = const [],
    AnimationBackend? fallback,
  })  : _backends = List.of(backends),
        _fallback = fallback ?? WidgetFallbackBackend();

  final List<AnimationBackend> _backends;
  final AnimationBackend _fallback;
  final Map<AnimationKey, _Registration> _registry = {};

  /// 登记动画键。[preferred] 为空则按后端登记顺序选第一个支持者。
  void register(AnimationKey key, AnimationKind kind,
      {AnimationEngine? preferred}) {
    _registry[key] = _Registration(kind, preferred);
  }

  @override
  bool isAvailable(AnimationKey key) => _registry.containsKey(key);

  @override
  AnimationHandle create(AnimationKey key) {
    final reg = _registry[key];
    if (reg == null) {
      throw ArgumentError.value(
          key.value, 'key', 'animation key not registered');
    }
    final candidates = _backends.where((b) =>
        (reg.preferred == null || b.engine == reg.preferred) &&
        b.supports(key, reg.kind));
    AnimationDriver? driver;
    for (final b in candidates) {
      try {
        driver = b.createDriver(key, reg.kind);
        break;
      } catch (_) {
        // 加载失败，试下一个，最后回退 widget。
      }
    }
    driver ??= _fallback.createDriver(key, reg.kind);
    return _Handle(key, reg.kind, driver);
  }
}

class _Handle implements AnimationHandle {
  _Handle(this.key, this.kind, this._driver) {
    _driver.onCompleted = _onCompleted;
  }

  @override
  final AnimationKey key;
  @override
  final AnimationKind kind;
  final AnimationDriver _driver;
  final List<AnimationListener> _listeners = [];
  AnimationPlayState _state = AnimationPlayState.idle;
  bool _disposed = false;

  @override
  AnimationPlayState get playState => _state;

  void _emit(AnimationEvent e) {
    for (final l in List.of(_listeners)) {
      l(e);
    }
  }

  void _onCompleted() {
    if (_disposed || _state != AnimationPlayState.playing) return;
    _state = AnimationPlayState.completed;
    _emit(AnimationEvent(AnimationEventType.completed, key));
  }

  @override
  void play() {
    if (_disposed) return;
    try {
      _driver.start();
    } catch (e) {
      _state = AnimationPlayState.failed;
      _emit(
          AnimationEvent(AnimationEventType.failed, key, error: e.toString()));
      return;
    }
    _state = AnimationPlayState.playing;
    _emit(AnimationEvent(AnimationEventType.started, key));
  }

  @override
  void pause() {
    if (_disposed || _state != AnimationPlayState.playing) return;
    _driver.pause();
    _state = AnimationPlayState.paused;
    _emit(AnimationEvent(AnimationEventType.paused, key));
  }

  @override
  void resume() {
    if (_disposed || _state != AnimationPlayState.paused) return;
    _driver.resume();
    _state = AnimationPlayState.playing;
    _emit(AnimationEvent(AnimationEventType.resumed, key));
  }

  @override
  void setState(String state) {
    if (kind != AnimationKind.stateMachine) {
      throw UnsupportedError('setState only for stateMachine animations');
    }
    if (_disposed) return;
    _driver.setState(state);
    _emit(AnimationEvent(AnimationEventType.stateChanged, key, state: state));
  }

  @override
  void Function() listen(AnimationListener listener) {
    _listeners.add(listener);
    return () => _listeners.remove(listener);
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _listeners.clear();
    _driver.dispose();
  }
}
