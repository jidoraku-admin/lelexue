import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/learn/explain_data.dart';
import 'package:shared/explain/explain.dart';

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

  // 决定 0095：可选起止秒数（一部单元片挂到多课时，本课只放这一段；没填就从头放）。
  // 只能写在已定稿条目上，0 ≤ startSec < endSec。
  void checkRange(String where, Map<String, dynamic> e) {
    final s = e['startSec'], t = e['endSec'];
    if (s == null && t == null) return;
    expect(e['status'], '已定稿', reason: '$where 待片不得写起止');
    expect(s is num && s >= 0, isTrue, reason: '$where startSec');
    expect(
      t is num && s is num && t > s,
      isTrue,
      reason: '$where endSec 须大于 startSec',
    );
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
      checkRange(
        e['lessonId'] as String,
        e['explainFilm'] as Map<String, dynamic>,
      );
    }
    // 决定 0095：单元级条目（绪论、跨学科实践等不属于某一课的整部片），可无
    for (final f
        in (m['unitFilms'] as List? ?? const []).cast<Map<String, dynamic>>()) {
      final who = '${f['unit']} ${f['title']}';
      expect(
        (f['title'] as String? ?? '').isNotEmpty,
        isTrue,
        reason: '$who 片名',
      );
      checkFilm(who, f['film'] as Map<String, dynamic>);
      checkRange(who, f['film'] as Map<String, dynamic>);
    }
    for (final s in stories) {
      checkFilm(s['unit'] as String, s['storyFilm'] as Map<String, dynamic>);
    }
  });

  test('起止秒数检查能识别不合规条目（决定 0095）', () {
    expect(
      () => checkRange('x', {'status': '待片', 'startSec': 1, 'endSec': 2}),
      throwsA(isA<TestFailure>()),
    );
    expect(
      () => checkRange('x', {'status': '已定稿', 'startSec': 5, 'endSec': 5}),
      throwsA(isA<TestFailure>()),
    );
    checkRange('x', {'status': '已定稿', 'startSec': 0, 'endSec': 12.5});
    checkRange('x', {'status': '待片'});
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

  test('应用内清单副本与 docs/data 清单逐课状态、版本、文件名、起止秒数一致', () {
    final app = appCopy();
    expect(app.keys.toSet(), entries.map((e) => e['lessonId']).toSet());
    for (final e in entries) {
      final a = app[e['lessonId']] as Map;
      final d = e['explainFilm'] as Map;
      for (final k in ['status', 'version', 'fileName', 'startSec', 'endSec']) {
        expect(a[k], d[k], reason: '${e['lessonId']} $k');
      }
    }
  });

  test('学习页讲解库读清单：已定稿就放行（自查定稿标记、清单文件名、起止秒数），待片不给片', () {
    final scripts = File('assets/rj/g9a/learn/explain_scripts.json')
        .readAsStringSync();
    String short(String id) => id.split('.').skip(3).join('.');
    final lib = parseExplainScripts(
      scripts,
      short,
      manifestRaw: File('assets/rj/g9a/learn/film_manifest.json')
          .readAsStringSync(),
    );
    for (final e in entries) {
      final id = e['lessonId'] as String;
      final f = e['explainFilm'] as Map<String, dynamic>;
      final clips = lib[short(id)]!.clips;
      if (f['status'] == '已定稿') {
        final c = clips.single;
        expect(c.isPlayable, isTrue, reason: id);
        expect(c.videoPath, f['fileName'], reason: id);
        // 决定 0095 第 4 条：只写固定标记，不写人名
        expect(c.reviewedBy, chemistrySelfCheckMark, reason: id);
        expect(c.start, ExplainClip.secToDuration(f['startSec']), reason: id);
        expect(c.end, ExplainClip.secToDuration(f['endSec']), reason: id);
      } else {
        expect(clips, isEmpty, reason: '$id 待片不给片');
      }
    }
  });

  test('放行只看清单：讲解稿里的片是占位也放行；清单待片不给片；没有清单时占位片不放行', () {
    final scripts = File('assets/rj/g9a/learn/explain_scripts.json')
        .readAsStringSync();
    String short(String id) => id.split('.').skip(3).join('.');
    const id = 'chemistry.g9.v1.u02.l1';
    final fake = jsonEncode({
      'lessons': [
        {
          'lessonId': id,
          'explainFilm': {
            'status': '已定稿',
            'fileName': 'cd/x-v2.mp4',
            'startSec': 10,
            'endSec': 20.5,
          },
        },
        {
          'lessonId': 'chemistry.g9.v1.u02.x1',
          'explainFilm': {'status': '待片', 'fileName': null},
        },
      ],
    });
    final lib = parseExplainScripts(scripts, short, manifestRaw: fake);
    final c = lib['u02.l1']!.clips.single;
    expect(c.isPlayable, isTrue);
    expect(c.videoPath, 'cd/x-v2.mp4');
    expect(c.reviewedBy, chemistrySelfCheckMark);
    expect(c.start, const Duration(seconds: 10));
    expect(c.end, const Duration(milliseconds: 20500));
    expect(lib['u02.x1']!.clips, isEmpty);
    expect(lib['u03.l3']!.clips, isEmpty, reason: '清单缺条目不给片');
    final noManifest = parseExplainScripts(scripts, short);
    expect(noManifest.values.every((l) => l.playableClip == null), isTrue);
  });
}
