import 'dart:async';
import 'dart:io';

import 'package:lelexue_physics/core/catalog.dart';

/// 所有测试共用：先从磁盘读默认册目录（PH-IN-21），页面与纯逻辑测试可同步读目录。
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final editions = File('assets/editions.json').readAsStringSync();
  final m = RegExp(r'"catalog":\s*"([^"]+)"').firstMatch(editions)!;
  PhysicsCatalog.current = PhysicsCatalog.parse(
    File('assets/${m.group(1)}').readAsStringSync(),
  );
  await testMain();
}
