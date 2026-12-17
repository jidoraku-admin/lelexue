// PH-IN-22：资源路径带版本与册。换册只换数据：临时目录放一份最小目录与关卡索引，不改 .dart 即可读到。
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/catalog.dart';
import 'package:lelexue_physics/core/physics_assets.dart';
import 'package:lelexue_physics/data/level_repository.dart';

class _DirBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final bytes = File(key).readAsBytesSync();
    return ByteData.sublistView(bytes);
  }
}

void main() {
  test('当前册路径来自目录的 root，不含写死版本', () {
    final root = PhysicsCatalog.current.root;
    expect(root.endsWith('/'), isTrue);
    expect(physicsData('a.json'), '${root}data/a.json');
    expect(physicsLearn('ch01.json'), '${root}learn/ch01.json');
    expect(File(PhysicsCatalog.current.levelsIndex).existsSync(), isTrue);
  });

  test('第二册假数据：临时目录最小册可经入口路径读到关卡索引', () async {
    final saved = PhysicsCatalog.current;
    final tmp = Directory.systemTemp.createTempSync('phys_vol_');
    try {
      final root = '${tmp.path}/';
      Directory('${root}data').createSync(recursive: true);
      File('${root}data/levels.json').writeAsStringSync(
        jsonEncode({'schema': 1, 'levels': <Object>[]}),
      );
      PhysicsCatalog.current = PhysicsCatalog.parse(
        jsonEncode({
          'schema': 1,
          'edition': 'x',
          'volume': 'g9a',
          'root': root,
          'levelsIndex': '${root}data/levels.json',
          'units': [
            {
              'code': 'u01',
              'title': 'A',
              'lessons': [
                {'title': 'a1'},
              ],
              'review': {'title': 'A 复习'},
              'boss': {'page': 'p', 'title': 'A Boss'},
            },
          ],
        }),
      );
      expect(LevelRepository.indexAsset, '${root}data/levels.json');
      final idx = await LevelRepository(_DirBundle()).loadIndex();
      expect(idx, isEmpty);
    } finally {
      PhysicsCatalog.current = saved;
      tmp.deleteSync(recursive: true);
    }
  });
}
