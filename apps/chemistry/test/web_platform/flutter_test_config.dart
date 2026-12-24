import 'dart:async';

/// Web 平台测试不装载磁盘目录数据（浏览器没有 dart:io），直接运行测试。
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await testMain();
}
