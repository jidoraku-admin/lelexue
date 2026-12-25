import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';

/// CH-79：单元目录的 storyFilm 与状态清单一致；待片不假装已有，不接旧片。
void main() {
  final status =
      jsonDecode(
            File(
              '../../docs/data/chinese-story-film-status.json',
            ).readAsStringSync(),
          )
          as Map;
  final films = (status['storyFilms'] as List).cast<Map>();
  final toc = TextbookToc.fromJson(
    jsonDecode(File('assets/tongbian/g3a/toc.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  test('8 个单元都有登记', () {
    expect(films.map((f) => f['unit']), [1, 2, 3, 4, 5, 6, 7, 8]);
  });

  for (final f in films) {
    test('第 ${f['unit']} 单元：状态与目录 storyFilm 一致', () {
      final film = toc.unit(f['unit'] as int)?.storyFilm;
      if (f['status'] == '待片') {
        expect(film, isNull, reason: '待片不得填 storyFilm');
        expect(f['workId'], isNull);
        expect(f['version'], isNull);
      } else {
        expect(f['status'], '已定稿');
        expect(film, isNotNull);
        expect(film!.id, f['workId']);
      }
    });
  }
}
