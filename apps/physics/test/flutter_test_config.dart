import 'dart:async';
import 'dart:io';

import 'package:lelexue_physics/core/catalog.dart';
import 'package:lelexue_physics/core/common_texts.dart';
import 'package:lelexue_physics/hub_texts.dart';

/// 全部测试共用：先从磁盘读目录（PH-IN-21），代码不再写死课表。
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  PhysicsCatalog.current = PhysicsCatalog.parse(
    File('assets/pep/g8a/data/catalog.json').readAsStringSync(),
  );
  HubTexts.cached = parseHubTexts(
    File('assets/pep/g8a/data/hub-ui.json').readAsStringSync(),
  );
  CommonText.cached = parseCommonTexts(
    File('assets/pep/g8a/data/common-ui.json').readAsStringSync(),
  );
  await testMain();
}
