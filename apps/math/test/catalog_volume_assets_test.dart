// MA-49-d：资源路径带版本与册；第二册假数据契约——临时目录只放最小目录与单元数据，
// 不改任何 .dart，即可按 editions.json 选册并取到该册的单元与学习数据路径。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/catalog/math_catalog.dart';

void main() {
  tearDown(MathCatalogRegistry.reset);

  test('现有册资源都在 assets/<版本>/<册>/ 下', () {
    final cat = MathCatalog.parse(
      File('assets/pep/g3a/catalog.json').readAsStringSync(),
    );
    expect(cat.assetBase, 'assets/pep/g3a');
    expect(cat.learnAssetPath(1), 'assets/pep/g3a/learn/unit01.json');
    expect(File(cat.learnAssetPath(1)).existsSync(), isTrue);
    for (final u in cat.units) {
      for (final f in [u.dataFile, u.applyDataFile]) {
        if (f == null) continue;
        expect(f.startsWith('${cat.assetBase}/'), isTrue, reason: f);
        expect(File(f).existsSync(), isTrue, reason: f);
      }
    }
    expect(Directory('assets/data').existsSync(), isFalse);
    expect(Directory('assets/learn').existsSync(), isFalse);
  });

  test('第二册假数据：不改 .dart，只换数据即可加载并定位资源', () async {
    final tmp = Directory.systemTemp.createTempSync('math_vol2');
    addTearDown(() => tmp.deleteSync(recursive: true));
    File('${tmp.path}/assets/editions.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        jsonEncode({
          'schema': 1,
          'subject': 'math',
          'defaultEdition': 'xyz',
          'defaultVolume': 'g9z',
          'editions': [
            {
              'code': 'xyz',
              'name': '假版',
              'grades': [
                {
                  'grade': 9,
                  'name': '九年级',
                  'stage': 'junior',
                  'volumes': [
                    {
                      'code': 'g9z',
                      'name': '假册',
                      'catalog': 'xyz/g9z/catalog.json',
                      'status': 'published',
                    },
                  ],
                },
              ],
            },
          ],
        }),
      );
    File('${tmp.path}/assets/xyz/g9z/catalog.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        jsonEncode({
          'edition': 'xyz',
          'volume': 'g9z',
          'kpPrefix': 'math.g9.v1',
          'units': [
            {
              'no': 1,
              'title': '假单元',
              'dataFile': 'assets/xyz/g9z/data/u01.json',
              'allowedGames': ['match'],
              'guideOpening': '你好',
              'entryText': '进入',
              'unlockLevel': 1,
              'lessons': [
                {
                  'no': 1,
                  'title': '假课',
                  'kps': ['math.g9.v1.u01.k001'],
                },
              ],
            },
          ],
        }),
      );
    final cat = await loadMathCatalog(
      (p) async => File('${tmp.path}/$p').readAsString(),
      force: true,
    );
    expect(cat.edition, 'xyz');
    expect(cat.volume, 'g9z');
    expect(cat.units.single.dataFile, startsWith(cat.assetBase));
    expect(cat.learnAssetPath(1), 'assets/xyz/g9z/learn/unit01.json');
  });
}
