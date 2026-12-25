import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/unit_manifest.dart';

/// C-IN-29：单元目录的 storyFilm 与成片清单（docs/data/chemistry-film-manifest.json）一致；
/// 待片不填 storyFilm，不接旧片；已定稿的 workId 与 storyFilm.id 一致。
void main() {
  final m = jsonDecode(
    File('../../docs/data/chemistry-film-manifest.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final stories = (m['storyFilms'] as List).cast<Map<String, dynamic>>();
  final units = parseUnitManifest(
    File('assets/rj/g9a/data/chemistry_units.json').readAsStringSync(),
  );

  test('7 个单元都有登记', () {
    expect(stories.map((s) => s['unit']), [
      for (var i = 1; i <= 7; i++) 'u0$i',
    ]);
  });

  for (final s in stories) {
    final id = s['unit'] as String;
    test('$id：状态与目录 storyFilm 一致', () {
      final n = int.parse(id.substring(1));
      final film = units.where((u) => u.unit == n).first.storyFilm;
      final f = s['storyFilm'] as Map<String, dynamic>;
      if (f['status'] == '待片') {
        expect(film, isNull, reason: '待片不得填 storyFilm');
      } else {
        expect(film, isNotNull);
        expect(film!.id, f['workId']);
      }
    });
  }
}
