// 所有测试共用：先把默认册目录装进 MathCatalogRegistry（MA-49-a）。
// 单元清单与课表已在目录数据里，测试从 assets 读同一份数据，不另写一份。
import 'dart:async';
import 'dart:io';

import 'package:lelexue_math/catalog/math_catalog.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await loadMathCatalog((path) async => File(path).readAsString());
  await testMain();
}
