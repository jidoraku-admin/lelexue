// MA-53：单元页最上方的「看故事」卡片（读目录 storyFilm，没有就不显示）。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/catalog/math_catalog.dart';
import 'package:lelexue_math/units/lesson_pages.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/story_film/story_film_all.dart';

const _film = {
  'id': 'f1',
  'title': '小狮的故事',
  'url': 'https://v.example/f1.mp4',
  'durationSec': 30,
  'subtitles': [
    {'startMs': 0, 'endMs': 2000, 'text': '从前'},
  ],
};

class _Fake implements StoryFilmBackend {
  _Fake({this.failOpen = false});
  final bool failOpen;
  bool played = false;
  @override
  Future<void> open(Uri uri) async {
    if (failOpen) throw Exception('net');
  }

  @override
  Future<void> play() async => played = true;
  @override
  Future<void> pause() async {}
  @override
  Future<void> seekTo(Duration position) async {}
  @override
  Duration get position => Duration.zero;
  @override
  Duration get duration => const Duration(seconds: 30);
  @override
  bool get isPlaying => false;
  @override
  bool get isFinished => false;
  @override
  void addListener(void Function() listener) {}
  @override
  void removeListener(void Function() listener) {}
  @override
  Future<void> dispose() async {}
}

void _install(Object? storyFilm) {
  final j = jsonDecode(
    File('assets/pep/g3a/catalog.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final u = (j['units'] as List).first as Map<String, dynamic>;
  if (storyFilm != null) u['storyFilm'] = storyFilm;
  MathCatalogRegistry.install(MathCatalog.parse(jsonEncode(j)));
}

Widget _page(_Fake fake) => MaterialApp(
  home: Scaffold(
    body: LessonListPage(
      unitNo: 1,
      read: (_, _) async => null,
      awardedKeys: () => const {},
      openStep: (_, _, _) {},
      storyBackendFactory: () => fake,
    ),
  ),
);

void main() {
  tearDown(() async {
    await loadMathCatalog((p) async => File(p).readAsString(), force: true);
  });

  test('目录有 storyFilm 就解析，没有或字段不全为 null', () {
    _install(_film);
    expect(unitSpecFor(1)!.storyFilm!.title, '小狮的故事');
    _install({'id': 'x'});
    expect(unitSpecFor(1)!.storyFilm, isNull);
    _install(null);
    expect(unitSpecFor(1)!.storyFilm, isNull);
  });

  testWidgets('没有片子：不显示卡片', (tester) async {
    _install(null);
    await tester.pumpWidget(_page(_Fake()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('unit-story-film')), findsNothing);
    expect(find.byType(StoryFilmCard), findsNothing);
  });

  testWidgets('有片子：卡片在最上方，不自动播放，点开才进播放页，跳过回单元页', (tester) async {
    _install(_film);
    final fake = _Fake();
    await tester.pumpWidget(_page(fake));
    await tester.pumpAndSettle();
    expect(find.byType(StoryFilmCard), findsOneWidget);
    final top = tester.getTopLeft(find.byKey(const Key('unit-story-film'))).dy;
    for (final k in ['knowledge-album', 'unit-challenge']) {
      final f = find.byKey(Key(k));
      if (f.evaluate().isNotEmpty) {
        expect(top, lessThan(tester.getTopLeft(f).dy));
      }
    }
    expect(fake.played, isFalse);
    await tester.tap(find.byType(StoryFilmCard));
    await tester.pumpAndSettle();
    expect(find.byType(StoryFilmPlayer), findsOneWidget);
    expect(fake.played, isFalse); // 点开也不自动播放
    await tester.tap(find.text('跳过'));
    await tester.pumpAndSettle();
    expect(find.byType(StoryFilmPlayer), findsNothing);
    expect(find.byKey(const Key('unit-story-film')), findsOneWidget);
  });

  testWidgets('加载失败：直接回单元页进入学习', (tester) async {
    _install(_film);
    await tester.pumpWidget(_page(_Fake(failOpen: true)));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(StoryFilmCard));
    await tester.pumpAndSettle();
    expect(find.byType(StoryFilmPlayer), findsNothing);
    expect(find.byKey(const Key('unit-story-film')), findsOneWidget);
  });
}
