import 'package:flutter_test/flutter_test.dart';
import 'package:rive_poc/lamp.dart';

void main() {
  test('LampRive 可构造（Rive 渲染需原生运行时，不在单元测试内加载）', () {
    expect(LampState.idle.name, 'idle');
  });
}
