/// Rive 适配器（S-12-h）。
///
/// 依据 决定 0023 第 2、4 条：Rive 用于状态机动画（灯灯待机、提示、鼓励、答错），
/// 经 [AnimationBackend] 接入封装，学科不直接依赖 rive 包。
/// 素材由 [RiveAssetResolver] 按资源键解析；解析不到或加载失败时抛异常，
/// 封装会回退到 widget 实现（S-12-b）。
/// 渲染层通过 [RiveDriver.machine] 取得状态机，交给 `RiveWidget` 使用。
library rive_backend;

import 'package:rive/rive.dart' show FileLoader;

import 'animation.dart';
import 'animation_impl.dart';

/// 资源键对应的 Rive 素材描述。
class RiveAsset {
  const RiveAsset({required this.loader, this.inputs = const {}});

  /// 素材加载器（`FileLoader.fromAsset(...)` 等，由接入方创建）。
  final FileLoader loader;

  /// 状态名到状态机输入名的映射；为空表示状态名即输入名。
  final Map<String, String> inputs;
}

/// 按资源键解析 Rive 素材；未登记返回 null。
typedef RiveAssetResolver = RiveAsset? Function(AnimationKey key);

/// 状态机输入的最小抽象，由渲染层绑定到真实 Rive 状态机；测试可用假实现。
abstract class RiveMachineInputs {
  /// 触发名为 [input] 的输入；输入不存在时抛 [ArgumentError]。
  void fire(String input);

  /// 开始或停止推进（暂停时为 false）。
  set active(bool value);
}

/// Rive 驱动：把封装的播放、暂停与状态切换转为状态机输入。
class RiveDriver extends AnimationDriver {
  RiveDriver(this.asset, this.kind);

  final RiveAsset asset;
  final AnimationKind kind;
  RiveMachineInputs? _machine;
  bool _started = false;
  bool _active = false;
  String? _pendingState;

  /// 渲染层加载完成后绑定状态机；绑定前的状态切换会在绑定时补发。
  void bind(RiveMachineInputs machine) {
    _machine = machine;
    machine.active = _active;
    final pending = _pendingState;
    if (pending != null) {
      _pendingState = null;
      machine.fire(asset.inputs[pending] ?? pending);
    }
  }

  RiveMachineInputs? get machine => _machine;

  @override
  void start() {
    _started = true;
    _active = true;
    _machine?.active = true;
  }

  @override
  void pause() {
    _active = false;
    _machine?.active = false;
  }

  @override
  void resume() {
    if (!_started) return;
    _active = true;
    _machine?.active = true;
  }

  @override
  void setState(String state) {
    final m = _machine;
    if (m == null) {
      _pendingState = state;
      return;
    }
    m.fire(asset.inputs[state] ?? state);
  }

  /// 渲染层在一次性动画播完时调用。
  void complete() {
    _active = false;
    onCompleted?.call();
  }

  @override
  void dispose() {
    _active = false;
    _machine?.active = false;
    _machine = null;
  }
}

/// Rive 后端：只支持状态机与一次性特效，模拟类交给 Flame。
class RiveBackend extends AnimationBackend {
  RiveBackend(this.resolver);

  final RiveAssetResolver resolver;

  @override
  AnimationEngine get engine => AnimationEngine.rive;

  @override
  bool supports(AnimationKey key, AnimationKind kind) =>
      kind != AnimationKind.simulation && resolver(key) != null;

  @override
  AnimationDriver createDriver(AnimationKey key, AnimationKind kind) {
    final asset = resolver(key);
    if (asset == null) {
      throw StateError('rive asset not found: ${key.value}');
    }
    return RiveDriver(asset, kind);
  }
}
