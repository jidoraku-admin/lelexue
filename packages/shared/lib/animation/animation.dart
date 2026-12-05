/// 动画封装接口定义（S-12-a）。
///
/// 依据 决定 0041 第 1、2 条：接口与引擎无关，统一 API（播放、暂停、事件回调、资源键）。
/// Flame、Rive、Lottie 或 widget 回退都由实现（S-12-b）在内部决定，学科只依赖本接口。
/// 本文件只含接口与数据类型，不含任何引擎依赖。
library animation;

/// 动画资源键：学科用键引用动画，不写文件路径，不认识引擎。
/// 格式：小写字母、数字、下划线、点，点分隔层级，例如 `chemistry.c0.lamp_idle`。
class AnimationKey {
  AnimationKey(this.value) {
    if (!_pattern.hasMatch(value)) {
      throw ArgumentError.value(value, 'value', 'invalid animation key');
    }
  }

  static final RegExp _pattern = RegExp(r'^[a-z0-9_]+(\.[a-z0-9_]+)*$');

  final String value;

  @override
  bool operator ==(Object other) =>
      other is AnimationKey && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'AnimationKey($value)';
}

/// 动画类型，对应 0023：模拟、状态机、一次性特效。
enum AnimationKind { simulation, stateMachine, oneShot }

/// 播放状态。
enum AnimationPlayState { idle, playing, paused, completed, failed }

/// 事件类型。
enum AnimationEventType {
  started,
  paused,
  resumed,
  completed,
  failed,
  stateChanged
}

/// 动画事件，回调只带最少信息。
class AnimationEvent {
  const AnimationEvent(this.type, this.key, {this.state, this.error});

  final AnimationEventType type;
  final AnimationKey key;

  /// 状态机动画切换后的状态名（仅 [AnimationEventType.stateChanged]）。
  final String? state;

  /// 失败原因（仅 [AnimationEventType.failed]）。
  final String? error;
}

typedef AnimationListener = void Function(AnimationEvent event);

/// 单个动画的播放句柄。
abstract class AnimationHandle {
  AnimationKey get key;
  AnimationKind get kind;
  AnimationPlayState get playState;

  /// 开始或从头播放。
  void play();

  /// 暂停；非 playing 状态时无操作。
  void pause();

  /// 从暂停处继续；非 paused 状态时无操作。
  void resume();

  /// 状态机动画切换状态；其他类型抛 [UnsupportedError]。
  void setState(String state);

  /// 订阅事件，返回取消订阅函数。
  void Function() listen(AnimationListener listener);

  /// 释放资源；之后不再回调。
  void dispose();
}

/// 动画服务：按资源键创建句柄。
abstract class AnimationService {
  /// 创建句柄。键未注册时抛 [ArgumentError]。
  AnimationHandle create(AnimationKey key);

  /// 键是否可用（含回退到 widget 的实现）。
  bool isAvailable(AnimationKey key);
}
