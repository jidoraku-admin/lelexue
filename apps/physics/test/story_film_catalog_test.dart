import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/catalog.dart';

// PH-IN-32：单元目录的 storyFilm 与成片清单（docs/data/physics-film-manifest.json）逐单元对账。
// 「待片」单元目录里不得带片（不接旧片，章页不显示卡片）；「已定稿」单元目录必须带同一作品号与版本的片。
void main() {
  final manifest =
      jsonDecode(
            File('../../docs/data/physics-film-manifest.json')
                .readAsStringSync(),
          )
          as Map<String, dynamic>;
  final cat = PhysicsCatalog.parse(
    File('assets/pep/g8a/data/catalog.json').readAsStringSync(),
  );

  test('清单 6 个单元与目录单元数一致', () {
    expect((manifest['units'] as List).length, 6);
    expect(cat.units.length, 6);
  });

  test('待片单元目录无片；已定稿单元目录片与清单一致', () {
    final ready = <int>[];
    final waiting = <int>[];
    for (final u in manifest['units'] as List) {
      final n = (u as Map)['unit'] as int;
      final f = u['storyFilm'] as Map;
      final inCat = cat.units[n - 1].storyFilm;
      if (f['status'] == '已定稿') {
        ready.add(n);
        expect(inCat, isNotNull, reason: '第$n单元已定稿，目录须接入');
        expect(inCat!.id, f['workId']);
        expect(inCat.version, f['version']);
        // 文件名按 asset-production-pipeline.md 9.2 用连字符，版本写作 -v<版本>；旧写法 _v<版本> 也认
        expect(inCat.url, matches(RegExp('[-_]v${f['version']}\\.mp4\$')));
      } else {
        waiting.add(n);
        expect(f['status'], '待片');
        expect(inCat, isNull, reason: '第$n单元待片，目录不得带旧片');
      }
    }
    // ignore: avoid_print
    print('故事片 已接入单元：$ready；待片单元：$waiting');
    expect(ready.length + waiting.length, 6);
  });
}
