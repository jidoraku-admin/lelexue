import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/lamp/lamp_mascot.dart';
import 'package:lelexue_physics/lamp/lamp_state_machine.dart';

void main() {
  test('事件映射与动效时长不超过分镜上限', () {
    expect(lampTargetFor(LampEvent.onTap), LampState.hint);
    expect(lampTargetFor(LampEvent.onLevelPass), LampState.cheer);
    expect(lampTargetFor(LampEvent.onWrong), LampState.wrong);
    expect(lampMotionSeconds(LampState.hint), lessThanOrEqualTo(3));
    expect(lampMotionSeconds(LampState.wrong), lessThanOrEqualTo(2));
  });

  test('动效中不打断，排队至多 1 个取最新，结束后进入排队态', () {
    final m = LampStateMachine();
    m.fire(LampEvent.onTap);
    m.fire(LampEvent.onCorrect);
    m.fire(LampEvent.onWrong);
    expect(m.state, LampState.hint);
    expect(m.queued, LampState.wrong);
    m.motionEnded();
    expect(m.state, LampState.wrong);
    m.motionEnded();
    expect(m.state, LampState.idle);
  });

  test('气泡关闭回待机；概念动画模式忽略答错', () {
    final m = LampStateMachine(conceptOnly: true);
    m.fire(LampEvent.onWrong);
    expect(m.state, LampState.idle);
    m.fire(LampEvent.onTap);
    m.fire(LampEvent.onBubbleClose);
    expect(m.state, LampState.idle);
  });
}
