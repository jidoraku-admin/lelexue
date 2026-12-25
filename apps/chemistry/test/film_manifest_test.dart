import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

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
      checkFilm(e['lessonId'] as String, e['explainFilm'] as Map<String, dynamic>);
    }
    for (final s in stories) {
      checkFilm(s['unit'] as String, s['storyFilm'] as Map<String, dynamic>);
    }
  });

  test('输出已接入/待片课次清单', () {
    final done = <String>[], wait = <String>[];
    for (final e in entries) {
      ((e['explainFilm'] as Map)['status'] == '已定稿' ? done : wait)
          .add(e['lessonId'] as String);
    }
    // ignore: avoid_print
    print('已接入 ${done.length}：$done\n待片 ${wait.length}：$wait');
    expect(done.length + wait.length, entries.length);
  });
}
