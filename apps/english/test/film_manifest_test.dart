import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/explain_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/story_film/story_film.dart';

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

// EN-T-412：成片清单（docs/data/english-film-manifest.json）数据测试与待片兜底组件测试。
void main() {
  final m = jsonDecode(
    File('../../docs/data/english-film-manifest.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final lessons = (m['lessons'] as List).cast<Map<String, dynamic>>();
  final units = (m['storyFilms'] as List).cast<Map<String, dynamic>>();
  final explain = jsonDecode(
    File('assets/data/pep/explain_manifest.json').readAsStringSync(),
  );
  final explainIds = [
    for (final l in explain['lessons'] as List) l['lessonId'] as String,
  ];

  void checkEntry(String where, Map<String, dynamic> e) {
    final status = e['status'];
    expect(['已定稿', '待片'], contains(status), reason: where);
    if (status == '已定稿') {
      final v = e['version'];
      expect(v, isA<int>(), reason: '$where 版本号');
      expect(e['workId'], isA<String>(), reason: '$where 作品号');
      final file = e['fileName'] as String? ?? '';
      expect(
        file.contains('_v$v') || RegExp(r'[0-9a-f]{8,}').hasMatch(file),
        isTrue,
        reason: '$where 文件名须带版本或哈希',
      );
      expect(
        (e['subtitleFile'] as String? ?? '').isNotEmpty,
        isTrue,
        reason: '$where 字幕',
      );
    } else {
      for (final k in ['workId', 'version', 'fileName', 'subtitleFile']) {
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

  test('清单逐课覆盖 18 课与 6 个单元，课号与讲解清单一致', () {
    expect(lessons.map((e) => e['lessonId']).toList(), explainIds);
    expect(lessons.length, 18);
    expect(units.map((e) => e['unit']).toList(), [
      for (var i = 1; i <= 6; i++) 'u$i',
    ]);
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
    // 决定 0095：单元级条目（字母、Reading time、复习单元等不属于某一课的整部片），可无
    for (final f in (m['unitFilms'] as List? ?? const []).cast<Map<String, dynamic>>()) {
      final who = '${f['unit']} ${f['title']}';
      expect((f['title'] as String? ?? '').isNotEmpty, isTrue, reason: '$who 片名');
      checkEntry(who, f['film'] as Map<String, dynamic>);
      checkRange(who, f['film'] as Map<String, dynamic>);
    }
    for (final u in units) {
      checkEntry('${u['unit']} 故事片', u['storyFilm'] as Map<String, dynamic>);
    }
    // ignore: avoid_print
    print('已接入 ${done.length} 课：$done；待片 ${pending.length} 课：$pending');
    expect(done.length + pending.length, 18);
  });

  test('起止秒数检查能识别不合规条目（决定 0095）', () {
    expect(() => checkRange('x', {'status': '待片', 'startSec': 1, 'endSec': 2}),
        throwsA(isA<TestFailure>()));
    expect(() => checkRange('x', {'status': '已定稿', 'startSec': 5, 'endSec': 5}),
        throwsA(isA<TestFailure>()));
    checkRange('x', {'status': '已定稿', 'startSec': 0, 'endSec': 12.5});
    checkRange('x', {'status': '待片'});
  });

  test('应用内清单 film_manifest.json 与 docs/data 清单内容一致', () {
    final asset = jsonDecode(
      File('assets/data/pep/film_manifest.json').readAsStringSync(),
    );
    expect(asset, m);
  });

  test('换版本只改清单数据：已定稿出可播片（文件名带版本），待片无片', () {
    final raw = (explain['lessons'] as List).first;
    final base = ExplainLesson.tryFromJson(raw)!;
    Map<String, dynamic> film(Map<String, dynamic> e) => {
      'updated': '2026-12-25',
      'lessons': [
        {'lessonId': base.lessonId, 'explain': e},
      ],
    };
    final done = applyFilmManifest(
      base,
      film({
        'status': '已定稿',
        'workId': 'w1',
        'version': 2,
        'fileName': 'u1a_v2.mp4',
        'subtitleFile': 'u1a_v2.vtt',
      }),
    );
    expect(done.playableClip?.videoPath, 'u1a_v2.mp4');
    expect(done.playableClip?.reviewedBy, '自查定稿，未经真人签字');
    expect(done.playableClip?.reviewedBy, englishSelfCheckMark);
    final v3 = applyFilmManifest(
      base,
      film({
        'status': '已定稿',
        'workId': 'w1',
        'version': 3,
        'fileName': 'u1a_v3.mp4',
        'subtitleFile': 'u1a_v3.vtt',
      }),
    );
    expect(v3.playableClip?.videoPath, 'u1a_v3.mp4');
    final pending = applyFilmManifest(
      base,
      film({'status': '待片', 'fileName': null}),
    );
    expect(pending.playableClip, isNull);
    expect(applyFilmManifest(base, null).lessonId, base.lessonId);
  });

  // 待片课：讲解页出文字兜底，不出播放入口。12-26 起 18 课都已定稿，这里用清单写成待片的条目验证兜底。
  for (final key in [('Unit 1', 2), ('Unit 3', 1), ('Unit 6', 3)]) {
    testWidgets('${key.$1} 第 ${key.$2} 课清单写待片时显示文字兜底', (t) async {
      final id = explainLessonId(key.$1, key.$2)!;
      final loaded = (await t.runAsync(
        () => loadExplainLesson(key.$1, key.$2),
      ))!;
      final lesson = applyFilmManifest(loaded, {
        'lessons': [
          {
            'lessonId': id,
            'explain': {'status': '待片', 'fileName': null},
          },
        ],
      });
      expect(lesson.playableClip, isNull);
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(home: ExplainPage(lesson: lesson)));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
    });
  }

  // 已定稿课：清单填了版本就出播放入口（点击才播），不出文字兜底；换版本只改清单数据。
  for (final key in [('Unit 2', 1), ('Unit 4', 2), ('Unit 5', 3)]) {
    testWidgets('${key.$1} 第 ${key.$2} 课已定稿：出播放入口，点击才播放', (t) async {
      StoryFilmConfig.baseUrl = 'https://cdn.test/';
      addTearDown(() => StoryFilmConfig.baseUrl = '');
      final id = explainLessonId(key.$1, key.$2)!;
      final base = (await t.runAsync(() => loadExplainLesson(key.$1, key.$2)))!;
      final lesson = applyFilmManifest(base, {
        'updated': '2026-12-25',
        'lessons': [
          {
            'lessonId': id,
            'explain': {
              'status': '已定稿',
              'workId': 'w-$id',
              'version': 2,
              'fileName': '${id}_v2.mp4',
              'subtitleFile': '${id}_v2.vtt',
            },
          },
        ],
      });
      final backend = _FakeBackend();
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: ExplainPage(lesson: lesson, backendFactory: () => backend),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byKey(const Key('explainTextFallback')), findsNothing);
      expect(backend.opened.toString(), endsWith('${id}_v2.mp4'));
      expect(backend.playing, isFalse, reason: '不自动播放');
      await t.tap(find.text('播放'));
      await t.pumpAndSettle();
      expect(backend.playing, isTrue);
      expect(find.text('暂停'), findsOneWidget);
    });
  }
}
