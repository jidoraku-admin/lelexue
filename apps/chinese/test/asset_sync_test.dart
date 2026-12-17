import 'volume_paths.dart';

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 册数据目录；换版本、换册只改这一处（CH-69-e T1、T7）。
const editionDir = testVolumeDir;
const docDataDir = '../../docs/data';

void main() {
  // 遍历册目录全部 json：凡 docs/data 有同名拷贝的，必须逐字节一致。
  final assets =
      Directory(editionDir)
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  test('册目录里有数据文件', () {
    expect(assets, isNotEmpty);
  });

  for (final asset in assets) {
    final name = asset.uri.pathSegments.last;
    final doc = File('$docDataDir/$name');
    if (!doc.existsSync()) continue;
    test('$editionDir/$name 与 docs/data 同源（逐字节一致）', () {
      expect(asset.readAsStringSync(), doc.readAsStringSync());
    });
  }

  test('每册至少有一个文件与 docs/data 同源比对', () {
    final compared = assets.where(
      (f) => File('$docDataDir/${f.uri.pathSegments.last}').existsSync(),
    );
    expect(compared, isNotEmpty);
  });
}
