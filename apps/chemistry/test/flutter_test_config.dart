import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:lelexue_chemistry/content/chemistry_catalog.dart';
import 'package:lelexue_chemistry/content/chemistry_edition.dart';

/// 每个测试文件启动前，把目录数据（C-IN-19）从磁盘装入，
/// 让直接使用课表、知识点表的测试读到数据文件的内容，而不是手抄一份。
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final catalog = parseChemistryCatalog(
    File(chemistryCatalogAssetPath).readAsStringSync(),
    unitTitles: _unitTitles(),
  );
  installChemistryCatalog(catalog);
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
