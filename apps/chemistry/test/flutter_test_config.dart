import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_catalog.dart';
import 'package:lelexue_chemistry/content/chemistry_edition.dart';

/// 每个测试文件启动前，把目录数据（C-IN-19）从磁盘装入，
/// 让直接使用课表、知识点表的测试读到数据文件的内容，而不是手抄一份。
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // 缺省册来自 editions.json（与 App 入口读法一致）。
  ChemistryEditions.parse(File(ChemistryEditions.assetPath).readAsStringSync())
      .install(null, null);
  final raw = File(chemistryCatalogAssetPath).readAsStringSync();
  final listed = jsonDecode(raw) as Map<String, dynamic>;
  final sources = <String, String>{
    for (final p in ((listed['animations'] ?? const {}) as Map).values)
      p as String: File(chemistryResolvePath(p)).readAsStringSync(),
  };
  final catalog = parseChemistryCatalog(
    raw,
    unitTitles: _unitTitles(),
    animationSources: sources,
  );
  installChemistryCatalog(catalog);
  // 玩到结算的两种屏幕：flutter test --dart-define=LX_SIZE=360x640（或 1905x840），
  // 让全部用例在该屏幕下重跑（用例自己设了尺寸的以它为准）。缺省不设，行为不变。
  const sizeSpec = String.fromEnvironment('LX_SIZE');
  if (sizeSpec.isNotEmpty) {
    final wh = sizeSpec.split('x').map(double.parse).toList();
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    setUp(() {
      final v = binding.platformDispatcher.implicitView!;
      v.physicalSize = Size(wh[0], wh[1]);
      v.devicePixelRatio = 1.0;
    });
    tearDown(() {
      final v = binding.platformDispatcher.implicitView!;
      v.resetPhysicalSize();
      v.resetDevicePixelRatio();
    });
  }
  await testMain();
}

Map<int, String> _unitTitles() {
  final root = jsonDecode(
    File(chemistryAssetPath('data/chemistry_units.json')).readAsStringSync(),
  ) as Map<String, dynamic>;
  return {
    for (final u in root['units'] as List)
      (u as Map<String, dynamic>)['unit'] as int: u['title'] as String,
  };
}
