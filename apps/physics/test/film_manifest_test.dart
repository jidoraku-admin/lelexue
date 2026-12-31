import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_explain.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/story_film/story_film.dart';

// PH-IN-89：成片清单（docs/data/physics-film-manifest.json）数据测试与待片兜底组件测试。
const _raw = '''
{"source":"测试","authored_by":"human","lessons":[
{"lessonId":"a","screens":[{"type":"phenomenon","text":"现象一"}]}]}
''';

class _FakeBackend implements StoryFilmBackend {
  final _ls = <void Function()>[];
  Uri? opened;
  bool playing = false;
  @override
  Future<void> open(Uri uri) async => opened = uri;
  @override
  Future<void> play() async {
    playing = true;
    for (final l in List.of(_ls)) {
      l();
    }
  }

  @override
  Future<void> pause() async => playing = false;
  @override
  Future<void> seekTo(Duration position) async {}
  @override
  Duration get position => Duration.zero;
  @override
  Duration get duration => const Duration(seconds: 40);
  @override
  bool get isPlaying => playing;
  @override
  bool get isFinished => false;
  @override
  void addListener(void Function() l) => _ls.add(l);
  @override
  void removeListener(void Function() l) => _ls.remove(l);
  @override
  Future<void> dispose() async {}
}

Map<String, dynamic> _manifest() => jsonDecode(
  File('../../docs/data/physics-film-manifest.json').readAsStringSync(),
);

void main() {
  final m = _manifest();
  final lessons = (m['lessons'] as List).cast<Map<String, dynamic>>();
  final units = (m['units'] as List).cast<Map<String, dynamic>>();
  final scripts = parseExplainScripts(
    File('assets/pep/g8a/explain/explain_scripts.json').readAsStringSync(),
  );

  void checkEntry(String where, Map<String, dynamic> e) {
    final status = e['status'];
    expect(['已定稿', '待片'], contains(status), reason: where);
    if (status == '已定稿') {
      final v = e['version'];
      expect(v, isA<int>(), reason: '$where 版本号');
      expect(e['workId'], isA<String>(), reason: '$where 作品号');
      final file = e['file'] as String? ?? '';
      expect(file.contains('_v$v') || RegExp(r'[0-9a-f]{8,}').hasMatch(file),
          isTrue,
          reason: '$where 文件名须带版本或哈希');
      expect((e['subtitleFile'] as String? ?? '').isNotEmpty, isTrue,
          reason: '$where 字幕');
    } else {
      for (final k in ['workId', 'version', 'file', 'subtitleFile']) {
        expect(e[k], isNull, reason: '$where 待片不得填 $k');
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
    expect(t is num && s is num && t > s, isTrue,
        reason: '$where endSec 须大于 startSec');
  }

<<<<<<< HEAD
  test('清单逐课覆盖学页 28 课与 6 个单元，课键与讲解稿一致', () {
    expect(lessons.map((e) => e['lessonId']).toSet(), scripts.keys.toSet());
    expect(lessons.length, 28);
=======
  test('清单逐课覆盖 24 课（含两节跨学科实践）与 6 个单元，课键与讲解稿一致', () {
    expect(lessons.map((e) => e['lessonId']).toSet(), scripts.keys.toSet());
    expect(lessons.length, 24);
>>>>>>> origin/main
    expect(units.map((e) => e['unit']).toList(), [1, 2, 3, 4, 5, 6]);
  });

  test('每条清单项合规；输出已接入/待片课次', () {
    final done = <String>[];
    final pending = <String>[];
    for (final l in lessons) {
      final e = l['explain'] as Map<String, dynamic>;
      checkEntry('${l['lessonId']} 讲解片', e);
      checkRange('${l['lessonId']} 讲解片', e);
      (e['status'] == '已定稿' ? done : pending).add(l['lessonId'] as String);
    }
    // 决定 0095：单元级条目（绪言、课外实践等不属于某一课的整部片），可无
    for (final f in (m['unitFilms'] as List? ?? const []).cast<Map<String, dynamic>>()) {
      final who = '第 ${f['unit']} 单元 ${f['title']}';
      expect((f['title'] as String? ?? '').isNotEmpty, isTrue, reason: '$who 片名');
      checkEntry(who, f['film'] as Map<String, dynamic>);
      checkRange(who, f['film'] as Map<String, dynamic>);
    }
    for (final u in units) {
      checkEntry('第 ${u['unit']} 单元故事片', u['storyFilm'] as Map<String, dynamic>);
    }
    // ignore: avoid_print
    print('已接入 ${done.length} 课：$done；待片 ${pending.length} 课：$pending');
<<<<<<< HEAD
    expect(done.length + pending.length, 28);
  });

  test('学页 28 课每课都有可播的片；同一部片里各课的起止段不重叠', () {
    final r = applyFilmManifest(
      scripts,
      File('assets/pep/g8a/explain/film_manifest.json').readAsStringSync(),
    );
    final learnKeys = <String>{
      for (var n = 1; n <= 6; n++)
        for (final l in parseLearnChapter(
          File('assets/pep/g8a/learn/ch0$n.json').readAsStringSync(),
        ))
          l.lessonId,
    };
    expect(learnKeys.length, 28);
    expect(r.keys.toSet(), learnKeys);
    final byFile = <String, List<(String, double, double)>>{};
    for (final k in learnKeys) {
      final c = r[k]!.playableClip;
      expect(c, isNotNull, reason: '$k 没有可播的片');
      if (c!.start != null && c.end != null) {
        byFile.putIfAbsent(c.videoPath, () => []).add((
          k,
          c.start!.inMilliseconds / 1000,
          c.end!.inMilliseconds / 1000,
        ));
      }
    }
    for (final e in byFile.entries) {
      final xs = [...e.value]..sort((a, b) => a.$2.compareTo(b.$2));
      for (var i = 1; i < xs.length; i++) {
        expect(
          xs[i].$2 >= xs[i - 1].$3 - 0.001,
          isTrue,
          reason: '${e.key}：${xs[i - 1].$1} 与 ${xs[i].$1} 的片段重叠',
        );
      }
    }
=======
    expect(done.length + pending.length, 24);
>>>>>>> origin/main
  });

  test('两节跨学科实践课（ch02-l5、ch03-l5）接上单元片：整部放，不裁起止', () {
    final r = applyFilmManifest(
      scripts,
      File('assets/pep/g8a/explain/film_manifest.json').readAsStringSync(),
    );
    final unitFiles = {
      for (final f in (m['unitFilms'] as List).cast<Map<String, dynamic>>())
        f['unit']: (f['film'] as Map)['file'],
    };
    for (final (key, unit) in [('ch02-l5', 2), ('ch03-l5', 3)]) {
      final c = r[key]!.playableClip;
      expect(c, isNotNull, reason: '$key 应有可播的片');
      expect(c!.videoPath, unitFiles[unit], reason: key);
      expect(c.start, isNull, reason: key);
      expect(c.end, isNull, reason: key);
    }
  });

  test('起止秒数检查能识别不合规条目（决定 0095）', () {
    expect(() => checkRange('x', {'status': '待片', 'startSec': 1, 'endSec': 2}),
        throwsA(isA<TestFailure>()));
    expect(() => checkRange('x', {'status': '已定稿', 'startSec': 5, 'endSec': 5}),
        throwsA(isA<TestFailure>()));
    checkRange('x', {'status': '已定稿', 'startSec': 0, 'endSec': 12.5});
    checkRange('x', {'status': '待片'});
  });

  test('app 内清单副本与 docs 清单一致', () {
    final app = jsonDecode(
      File('assets/pep/g8a/explain/film_manifest.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    Map<String, Object?> pick(Map l) => {'id': l['lessonId'], 'e': l['explain']};
    expect([for (final l in app['lessons'] as List) pick(l)],
        [for (final l in lessons) pick(l)]);
    expect(app['units'], m['units']);
    expect(app['updated'], m['updated']);
  });

  test('applyFilmManifest：已定稿课得到成片路径，待片课保持无片', () {
    const mf = '''
{"updated":"2026-12-25","lessons":[
{"lessonId":"ch01-l1","explain":{"status":"已定稿","workId":"w","version":2,"file":"x_v2.mp4","subtitleFile":"x_v2.vtt"}},
{"lessonId":"ch01-l2","explain":{"status":"待片"}}]}''';
    final r = applyFilmManifest(scripts, mf);
    expect(r['ch01-l1']!.clips.single.videoPath, 'x_v2.mp4');
    expect(r['ch01-l1']!.clips.single.reviewedBy, '自查定稿，未经真人签字');
    expect(r['ch01-l1']!.clips.single.reviewedBy, physicsSelfCheckMark);
    expect(r['ch01-l1']!.clips.single.isPlayable, isTrue);
    expect(r['ch01-l2']!.clips.where((c) => c.isPlayable), isEmpty);
    expect(applyFilmManifest(scripts, 'bad'), same(scripts));
  });

  // 没有片的课（讲解稿不套清单，即待片时的样子）：学页第一屏出文字讲解兜底，不出播放入口。
  // 12-26 起清单 22 课都已定稿，这里直接用不套清单的讲解数据。
  final texts = parseLearnTexts(
    File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
  );
  for (final key in ['ch03-l1', 'ch03-l3', 'ch03-l4']) {
    testWidgets('$key 无片显示文字兜底', (t) async {
      t.view.physicalSize = const Size(390, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: LearnLessonPage(
            title: 't',
            lesson: parseLearnChapter(_raw).first,
            texts: texts,
            explain: scripts[key],
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byKey(const Key('learn-explain')), findsOneWidget);
      expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
    });
  }

  // 已定稿课（用测试清单夹具，换版本只改清单）：学页出播放入口，点击才播。
  for (final key in ['ch01-l1', 'ch02-l1', 'ch05-l1']) {
    testWidgets('$key 已定稿显示播放入口，点击才播', (t) async {
      t.view.physicalSize = const Size(390, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final url = 'https://cdn.test/${key}_v3.mp4';
      final mf = jsonEncode({
        'updated': '2026-12-25',
        'lessons': [
          {
            'lessonId': key,
            'explain': {
              'status': '已定稿',
              'workId': 'w',
              'version': 3,
              'file': url,
              'subtitleFile': '${key}_v3.vtt',
            },
          },
        ],
      });
      final b = _FakeBackend();
      await t.pumpWidget(
        MaterialApp(
          home: LearnLessonPage(
            title: 't',
            lesson: parseLearnChapter(_raw).first,
            texts: texts,
            explain: applyFilmManifest(scripts, mf)[key],
            explainBackendFactory: () => b,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byKey(const Key('explainTextFallback')), findsNothing);
      expect(b.opened.toString(), url);
      expect(b.playing, isFalse);
      await t.tap(find.text('播放'));
      await t.pump();
      expect(b.playing, isTrue);
    });
  }
}
