import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_edition.dart';
import 'package:lelexue_chemistry/content/unit_manifest.dart';

// C-IN-24：每个单元有缩略图（由清单数据引用），缺图回退学科主插画。
void main() {
  final raw = File(
    'assets/rj/g9a/data/chemistry_units.json',
  ).readAsStringSync();
  final units = parseUnitManifest(raw);
  final fallback = parseUnitFallbackThumb(raw);

  tearDown(ChemistryEdition.reset);

  test('清单声明兜底图且文件存在', () {
    expect(fallback, isNotNull);
    expect(File('assets/rj/g9a/$fallback').existsSync(), isTrue);
  });

  test('每个单元都有 thumb，文件存在且是无字 SVG', () {
    for (final u in units) {
      expect(u.thumb, isNotNull, reason: '单元 ${u.unit} 缺 thumb');
      final f = File('assets/rj/g9a/${u.thumb}');
      expect(f.existsSync(), isTrue, reason: '${u.thumb} 不存在');
      final svg = f.readAsStringSync();
      expect(svg.startsWith('<svg'), isTrue);
      expect(svg.contains('<text'), isFalse, reason: '图内无字');
    }
    expect(units.map((u) => u.thumb).toSet().length, units.length);
  });

  test('路径随版本册拼出，缺图回退兜底', () {
    expect(
      unitThumbAssetPath(units.first, fallback!),
      'assets/rj/g9a/art/unit01.svg',
    );
    const bare = UnitManifestEntry(unit: 9, title: 't', questionSets: []);
    expect(unitThumbAssetPath(bare, fallback), 'assets/rj/g9a/$fallback');
    expect(unitThumbAssetPath(null, fallback), 'assets/rj/g9a/$fallback');
  });

  test('thumb 类型不对时报错', () {
    expect(
      () => parseUnitManifest(
        '{"units":[{"unit":1,"title":"a","questionSets":[],"thumb":3}]}',
      ),
      throwsFormatException,
    );
  });
}
