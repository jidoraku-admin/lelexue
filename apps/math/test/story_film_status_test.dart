import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/catalog/math_catalog.dart';

/// MA-54：单元目录的 storyFilm 与成片清单（docs/data/math-film-manifest.json）一致；
/// 待片不填 storyFilm，不接旧片；已定稿的 workId 与 storyFilm.id 一致。
void main() {
  final m = jsonDecode(
    File('../../docs/data/math-film-manifest.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final manifestUnits = (m['units'] as List).cast<Map<String, dynamic>>();
  final catalog = MathCatalog.parse(
    File('assets/pep/g3a/catalog.json').readAsStringSync(),
  );
  final seven = [for (var i = 1; i <= 7; i++) i];

  test('7 个单元都有登记', () {
    expect(manifestUnits.map((u) => u['unitNo']), seven);
    expect(catalog.units.map((u) => u.unitNo), seven);
  });

  for (final u in manifestUnits) {
    final no = u['unitNo'] as int;
    test('第$no单元：状态与目录 storyFilm 一致', () {
      final film = catalog.units.firstWhere((x) => x.unitNo == no).storyFilm;
      final f = u['storyFilm'] as Map<String, dynamic>;
      if (f['status'] == '待片') {
        expect(film, isNull, reason: '待片不得填 storyFilm');
      } else {
        expect(film, isNotNull);
        expect(film!.id, f['workId']);
      }
    });
  }
}
