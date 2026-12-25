import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/learn/explain_data.dart';

// C-IN-89 逐课成片清单数据测试：每课有条目；已定稿条目带版本、文件名带版本、字幕存在；待片不假装已有。
void main() {
  final m = jsonDecode(
    File('../../docs/data/chemistry-film-manifest.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final entries = (m['lessons'] as List).cast<Map<String, dynamic>>();
  final stories = (m['storyFilms'] as List).cast<Map<String, dynamic>>();

  Set<String> lessonIds() {
    final ids = <String>{};
    for (final f in Directory('assets/rj/g9a/learn').listSync()) {
      if (f is File && RegExp(r'unit0\d\.json$').hasMatch(f.path)) {
        final d = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
        for (final l in d['lessons'] as List) {
          ids.add((l as Map)['lessonId'] as String);
        }
      }
    }
    return ids;
  }

  void checkFilm(String who, Map<String, dynamic> f) {
    final s = f['status'];
    expect(['已定稿', '待片'], contains(s), reason: who);
    if (s == '已定稿') {
      final v = f['version'];
      expect(v, isNotNull, reason: '$who version');
      expect(f['workId'], isNotNull, reason: '$who workId');
      final name = f['fileName'] as String;
      expect(
        name.contains('$v') || RegExp(r'[0-9a-f]{8,}').hasMatch(name),
        isTrue,
        reason: '$who 文件名需带版本或哈希',
      );
      expect(
        (f['subtitleFile'] as String?)?.isNotEmpty,
        isTrue,
        reason: '$who 字幕',
      );
    } else {
      for (final k in ['workId', 'version', 'fileName', 'subtitleFile']) {
        expect(f[k], isNull, reason: '$who 待片不得填 $k');
      }
    }
  }

  test('清单与课表逐课一致，无缺无多', () {
    expect(entries.map((e) => e['lessonId']).toSet(), lessonIds());
    expect(entries.length, lessonIds().length);
  });

  test('每个条目状态合规', () {
    for (final e in entries) {
      checkFilm(
        e['lessonId'] as String,
        e['explainFilm'] as Map<String, dynamic>,
      );
    }
    for (final s in stories) {
      checkFilm(s['unit'] as String, s['storyFilm'] as Map<String, dynamic>);
    }
  });

  test('输出已接入/待片课次清单', () {
    final done = <String>[], wait = <String>[];
    for (final e in entries) {
      ((e['explainFilm'] as Map)['status'] == '已定稿' ? done : wait).add(
        e['lessonId'] as String,
      );
    }
    // ignore: avoid_print
    print('已接入 ${done.length}：$done\n待片 ${wait.length}：$wait');
    expect(done.length + wait.length, entries.length);
  });

  Map<String, dynamic> appCopy() => {
    for (final e
        in (jsonDecode(
              File('assets/rj/g9a/learn/film_manifest.json').readAsStringSync(),
            )['lessons']
            as List))
      (e as Map)['lessonId'] as String: e['explainFilm'],
  };

  test('应用内清单副本与 docs/data 清单逐课状态、版本、文件名一致', () {
    final app = appCopy();
    expect(app.keys.toSet(), entries.map((e) => e['lessonId']).toSet());
    for (final e in entries) {
      final a = app[e['lessonId']] as Map;
      final d = e['explainFilm'] as Map;
      for (final k in ['status', 'version', 'fileName']) {
        expect(a[k], d[k], reason: '${e['lessonId']} $k');
      }
    }
  });

  test('学习页讲解库读清单：待片不给片，已定稿才给片并用清单文件名', () {
    final scripts = File('assets/rj/g9a/learn/explain_scripts.json')
        .readAsStringSync();
    String short(String id) => id.split('.').skip(3).join('.');
    final lib = parseExplainScripts(
      scripts,
      short,
      manifestRaw: File('assets/rj/g9a/learn/film_manifest.json')
          .readAsStringSync(),
    );
    expect(lib.values.every((l) => l.clips.isEmpty), isTrue);
    // 假清单：把脚本里带 ready 片的课改成已定稿，应出片且路径取清单文件名。
    final root = jsonDecode(scripts) as Map;
    final ready = [
      for (final l in root['lessons'] as List)
        if ((l as Map)['clip'] is Map && l['clip']['status'] == 'ready')
          l['lessonId'] as String,
    ];
    if (ready.isEmpty) return; // 目前脚本里无 ready 片，仅验证待片分支
    final fake = jsonEncode({
      'lessons': [
        for (final id in ready)
          {
            'lessonId': id,
            'explainFilm': {'status': '已定稿', 'fileName': 'x_v2.mp4'},
          },
      ],
    });
    final lib2 = parseExplainScripts(scripts, short, manifestRaw: fake);
    expect(lib2[short(ready.first)]!.clips.single.videoPath, 'x_v2.mp4');
  });
}
