// 灯灯状态机占位（PH-107-b，Refs #5）。决定 0052：本期学科自绘占位，不含 Rive 文件；
// 状态、事件、时长与排队规则按 docs/product/physics-ch1-storyboard-lamp.md，供下一期 Rive 资产替换。
import 'lamp_mascot.dart';

enum LampEvent { onTap, onIdleTimeout20s, onCorrect, onLevelPass, onWrong, onBubbleClose }

/// 各态单次动效秒数（分镜：提示 ≤3，鼓励 ≤2，答错 ≤2；待机循环为 0）。
int lampMotionSeconds(LampState s) {
  switch (s) {
    case LampState.idle:
      return 0;
    case LampState.hint:
      return 3;
    case LampState.cheer:
    case LampState.wrong:
      return 2;
  }
}

/// 事件映射到目标状态；onBubbleClose 返回待机。
LampState lampTargetFor(LampEvent e) {
  switch (e) {
    case LampEvent.onTap:
    case LampEvent.onIdleTimeout20s:
      return LampState.hint;
    case LampEvent.onCorrect:
    case LampEvent.onLevelPass:
      return LampState.cheer;
    case LampEvent.onWrong:
      return LampState.wrong;
    case LampEvent.onBubbleClose:
      return LampState.idle;
  }
}

/// 状态机：动效进行中不打断，排队至多 1 个、取最新；动效结束或气泡关闭回待机。
/// 概念动画模式（conceptOnly）不进入答错态，答错事件忽略。
class LampStateMachine {
  LampStateMachine({this.conceptOnly = false});

  final bool conceptOnly;
  LampState _state = LampState.idle;
  LampState? _queued;

  LampState get state => _state;
  LampState? get queued => _queued;

  void fire(LampEvent e) {
    final target = lampTargetFor(e);
    if (e == LampEvent.onBubbleClose) {
      _toIdle();
      return;
    }
    if (conceptOnly && target == LampState.wrong) return;
    if (_state == LampState.idle) {
      _state = target;
    } else {
      _queued = target;
    }
  }

  /// 当前动效结束：回待机；有排队则立即进入排队态。
  void motionEnded() => _toIdle();

  void _toIdle() {
    final q = _queued;
    _queued = null;
    _state = q ?? LampState.idle;
  }
}
