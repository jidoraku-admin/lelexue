import 'dart:async';

/// Web 平台测试不读磁盘（dart:io 在浏览器不可用），故不加载目录；PH-IN-67。
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await testMain();
}
