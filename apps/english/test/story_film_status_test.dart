import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/unit_loader.dart';

/// EN-T-300：单元目录的 storyFilm 与状态清单一致；待片不假装已有。
void main() {
  final status = jsonDecode(
    File('../../docs/data/english-story-film-status.json').readAsStringSync(),
  ) as Map;
  final films = (status['storyFilms'] as List).cast<Map>();

  test('6 个单元都有登记', () {
    expect(films.map((f) => f['unit']),
        ['unit1', 'unit2', 'unit3', 'unit4', 'unit5', 'unit6']);
  });

  for (final f in films) {
    test('${f['unit']}：状态与目录 storyFilm 一致', () {
      final raw = File('assets/data/pep/${f['unit']}.json').readAsStringSync();
      final film = const UnitLoader().parse(raw).storyFilm;
      if (f['status'] == '待片') {
        expect(film, isNull, reason: '待片不得填 storyFilm');
        expect(f['workId'], isNull);
        expect(f['version'], isNull);
      } else {
        expect(f['status'], '已定稿');
        expect(film, isNotNull);
        expect(film!.version, f['version']);
        expect(film.id, f['workId']);
      }
    });
  }
}
