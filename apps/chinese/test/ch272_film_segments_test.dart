// CH-272：课里的成片片段——单元园地片的口语交际、习作等要点给入口（从对应秒数起放）；
// 古诗三首两课每首诗一屏，各配本课成片里的一段；清单里没有重复登记的「待片」。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/explain_loader.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/ui/learn_page.dart';
import 'package:lelexue_chinese/ui/unit_explain_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/story_film/story_film_all.dart';

import 'volume_paths.dart';

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

LessonLearn _lesson(int unit, int no) {
  final d = _json('$testVolumeDir/chinese-learn-unit$unit.json');
  return LessonLearn.fromJson(
    (d['lessons'] as List).cast<Map<String, dynamic>>().firstWhere(
      (l) => l['lesson'] == no,
    ),
  );
}

class _Fake implements StoryFilmBackend {
  final _ls = <void Function()>[];
  @override
  Future<void> open(Uri uri) async {}
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> seekTo(Duration p) async {}
  @override
  Duration get position => Duration.zero;
  @override
  Duration get duration => const Duration(seconds: 60);
  @override
  bool get isPlaying => false;
  @override
  bool get isFinished => false;
  @override
  void addListener(void Function() l) => _ls.add(l);
  @override
  void removeListener(void Function() l) => _ls.remove(l);
  @override
  Future<void> dispose() async {}
}

ExplainLesson _lessonFilm() => ExplainLesson.tryFromJson({
  'lessonId': 'u2-l4',
  'title': '古诗三首',
  'script': {'what': 'a', 'why': 'b', 'demo': 'c'},
  'clips': [
    {
      'id': 'c',
      'lessonId': 'u2-l4',
      'scriptPath': '',
      'videoPath': 'ch/ch-u2-clip-04-99d7e42d-v7.mp4',
      'reviewedBy': '自查定稿，未经真人签字',
      'reviewedAt': '2026-12-26',
      'durationSec': 214,
    },
  ],
})!;

Future<void> _pumpLearn(
  WidgetTester t,
  LessonLearn l, {
  required int start,
  ExplainLesson? explain,
  List<ExplainLesson> segments = const [],
}) async {
  t.view.physicalSize = const Size(800, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      home: LearnPage(
        lesson: l,
        startScreen: start,
        onComplete: () {},
        explain: explain,
        segments: segments,
        backendFactory: _Fake.new,
      ),
    ),
  );
}

void main() {
  final manifest = _json('$testVolumeDir/chinese-film-manifest.json');

  test('课里片段：9 课共 13 段，起止秒都落在整部园地片之内', () {
    final seg = parseLessonSegments(manifest);
    expect(
      {for (final e in seg.entries) e.key: e.value.length},
      {3: 2, 7: 1, 10: 2, 12: 1, 13: 1, 15: 1, 19: 1, 22: 2, 26: 2},
    );
    final dur = {
      for (final f in (manifest['unitFilms'] as List).cast<Map>())
        (f['film'] as Map)['file']: (f['film'] as Map)['durationSec'] as num,
    };
    for (final l in seg.values.expand((x) => x)) {
      final c = l.playableClip!;
      expect(c.hasRange, isTrue, reason: l.title);
      expect(c.start!, lessThan(c.end!), reason: l.title);
      expect(
        c.end!.inMilliseconds / 1000,
        lessThanOrEqualTo(dur[c.videoPath]!),
      );
      expect(c.videoPath, contains('garden'));
    }
  });

  test('清单里没有重复登记的「待片」同名片', () {
    expect(manifest['unit1Clips'], isNot(contains('clips')));
    final keys = <String>{};
    for (final f in (manifest['unitFilms'] as List).cast<Map>()) {
      expect(keys.add('${f['unit']}-${f['kind']}'), isTrue, reason: '$f');
    }
    expect(jsonEncode(manifest), isNot(contains('"status":"待片"')));
  });

  test('课页要点仍在（只多出入口，不改要点）', () {
    expect(
      _lesson(1, 3).keyPoints.join('|'),
      allOf(contains('口语交际讲暑假'), contains('习作猜猜他是谁')),
    );
  });

  testWidgets('第 3 课本课要点页：两个园地片段入口，点开进播放页', (t) async {
    final l = _lesson(1, 3);
    final seg = parseLessonSegments(manifest)[3]!;
    await _pumpLearn(t, l, start: l.screens.length, segments: seg);
    expect(find.byKey(const ValueKey('learn-segment-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('learn-segment-1')), findsOneWidget);
    expect(find.textContaining('0:06～0:29'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('learn-segment-1')));
    await t.pumpAndSettle();
    expect(find.byType(UnitExplainPage), findsOneWidget);
    expect(find.byKey(const ValueKey('unit-explain-player')), findsOneWidget);
  });

  testWidgets('没有片段的课本课要点页不出现入口', (t) async {
    final l = _lesson(1, 1);
    await _pumpLearn(t, l, start: l.screens.length);
    expect(find.byKey(const ValueKey('learn-segment-0')), findsNothing);
  });

  for (final c in [(2, 4, 77.5, 192.6), (7, 20, 53.8, 185.3)]) {
    test('第 ${c.$2} 课：三首诗各一屏，起止秒依次相接', () {
      final l = _lesson(c.$1, c.$2);
      final poems = l.screens.where((s) => s.type == 'poem').toList();
      expect(poems.length, 3);
      expect(poems.first.film!.startSec, c.$3);
      expect(poems.last.film!.endSec, c.$4);
      for (var i = 1; i < 3; i++) {
        expect(poems[i].film!.startSec, poems[i - 1].film!.endSec);
      }
      // 原有屏序不变：方法屏仍在小检查之前，回放屏号仍有效。
      expect(l.screens.last.type, 'check');
      expect(l.screens.indexWhere((s) => s.type == 'skill'), 4);
    });
  }

  test('默写要求写在对应那首诗上（第 4 课山行、第 20 课望天门山）', () {
    final four = _lesson(2, 4).screens.where((s) => s.type == 'poem').toList();
    expect(four[1].text, allOf(contains('《山行》'), contains('默写')));
    expect(four[0].text, isNot(contains('默写')));
    final twenty = _lesson(
      7,
      20,
    ).screens.where((s) => s.type == 'poem').toList();
    expect(twenty[1].text, allOf(contains('《望天门山》'), contains('默写')));
    expect(twenty[0].text, isNot(contains('默写')));
  });

  testWidgets('古诗屏：有本课成片时给「看这一段讲解」入口，没有则不显示', (t) async {
    final l = _lesson(2, 4);
    final first = l.screens.indexWhere((s) => s.type == 'poem');
    await _pumpLearn(t, l, start: first + 1, explain: _lessonFilm());
    expect(find.byKey(ValueKey('learn-film-${first + 1}')), findsOneWidget);
    expect(find.textContaining('《山行》'), findsWidgets);
    expect(find.textContaining('2:00～2:34'), findsOneWidget);
    await t.tap(find.byKey(ValueKey('learn-film-${first + 1}')));
    await t.pumpAndSettle();
    expect(find.byType(UnitExplainPage), findsOneWidget);

    await _pumpLearn(t, l, start: first + 1);
    expect(find.byKey(ValueKey('learn-film-${first + 1}')), findsNothing);
  });
}
