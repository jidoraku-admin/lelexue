import 'dart:async';

import 'package:lelexue_physics/core/lessons.dart';

import 'catalog_helper.dart';

/// 所有测试共用：先预置默认册目录，入口与进度映射读目录时不必再等异步读取。
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  primePhysicsCatalog(await loadTestCatalog());
  await testMain();
}
