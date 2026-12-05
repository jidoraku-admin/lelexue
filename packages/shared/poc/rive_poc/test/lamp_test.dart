import 'package:flutter_test/flutter_test.dart';
import 'package:rive_poc/lamp.dart';

void main() {
  test('灯灯四态各有 Rive 输入名', () {
    expect(LampState.values.length, 4);
    for (final s in LampState.values) {
      expect(lampInputNames[s], isNotEmpty);
    }
  });

  test('一次性状态结束后回落待机，重复触发不通知', () {
    final m = LampMachine();
    var n = 0;
    m.addListener(() => n++);
    m.trigger(LampState.cheer);
    m.trigger(LampState.cheer);
    expect(m.state, LampState.cheer);
    expect(n, 1);
    m.settle();
    expect(m.state, LampState.idle);
    expect(n, 2);
  });
}
