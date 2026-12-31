// MA-53：单元页最上方「看故事」入口（S-59-f 接入）：有片才显示，点开才播，看完进第一课，失败直接学习。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/catalog/math_catalog.dart';
import 'package:lelexue_math/units/lesson_pages.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/story_film/story_film.dart';

class _Fake implements StoryFilmBackend {
  _Fake({this.failOpen = false});
  final bool failOpen;
  final _ls = <void Function()>[];
  bool played = false;
  bool _playing = false;
  bool _fin = false;

  void _n() {
    for (final l in List.of(_ls)) {
      l();
    }
  }

  void finish() {
    _playing = false;
    _fin = true;
    _n();
  }

  @override
  Future<void> open(Uri uri) async {
    if (failOpen) throw Exception('net');
  }

  @override
  Future<void> play() async {
    played = true;
    _playing = true;
    _n();
  }

  @override
  Future<void> pause() async {
    _playing = false;
    _n();
  }

  @override
  Future<void> seekTo(Duration p) async {}
  @override
  Duration get position => Duration.zero;
  @override
  Duration get duration => const Duration(seconds: 60);
  @override
  bool get isPlaying => _playing;
  @override
  bool get isFinished => _fin;
  @override
  void addListener(void Function() l) => _ls.add(l);
  @override
  void removeListener(void Function() l) => _ls.remove(l);
  @override
  Future<void> dispose() async {}
}

const _film = StoryFilm(
  id: 'math-u01',
  title: '视视的第一个故事',
  url: 'https://films.example.com/math-u01.mp4',
  duration: Duration(seconds: 60),
);

Widget _page(StoryFilm? film, _Fake fake) => MaterialApp(
  home: Scaffold(
    body: LessonListPage(
      unitNo: 1,
      read: (unitNo, kind) async {
        if (kind != LessonStepKind.observe) return null;
        return File(unitSpecFor(unitNo)!.dataFile!).readAsStringSync();
      },
      awardedKeys: () => const {},
      openStep: (a, b, c, d) {},
      unlockAll: true,
      storyFilm: film,
      storyBackendFactory: () => fake,
    ),
  ),
);

void main() {
  testWidgets('没有 storyFilm：不显示卡片，单元页不变', (t) async {
    await t.pumpWidget(_page(null, _Fake()));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('story-film-card')), findsNothing);
    expect(find.byKey(const Key('math-lesson-1-1')), findsOneWidget);
  });

  testWidgets('有片：卡片在最上方，点开才播放（不自动播放），看完进第一课', (t) async {
    final fake = _Fake();
    // 宽屏：故事卡在课卡上方（手机上先课卡、后故事，见单元页模板）。
    t.view.physicalSize = const Size(1280, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_page(_film, fake));
    await t.pumpAndSettle();
    final card = find.byKey(const Key('story-film-card'));
    expect(card, findsOneWidget);
    final lesson = find.byKey(const Key('math-lesson-1-1'));
    expect(t.getTopLeft(card).dy < t.getTopLeft(lesson).dy, isTrue);
    expect(find.text('视视的第一个故事'), findsOneWidget);
    expect(fake.played, isFalse);

    await t.tap(find.text('视视的第一个故事'));
    await t.pumpAndSettle();
    expect(fake.played, isFalse); // 打开播放页也不自动播
    fake.finish();
    await t.pumpAndSettle();
    await t.tap(find.text('去学第一课'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('lesson-step-observe')), findsOneWidget);
  });

  testWidgets('跳过：回到单元页，不强制进课', (t) async {
    await t.pumpWidget(_page(_film, _Fake()));
    await t.pumpAndSettle();
    await t.tap(find.text('视视的第一个故事'));
    await t.pumpAndSettle();
    await t.tap(find.text('跳过'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('story-film-card')), findsOneWidget);
    expect(find.byKey(const Key('lesson-step-observe')), findsNothing);
  });

  testWidgets('加载失败：直接进入学习（第一课）', (t) async {
    await t.pumpWidget(_page(_film, _Fake(failOpen: true)));
    await t.pumpAndSettle();
    await t.tap(find.text('视视的第一个故事'));
    await t.pumpAndSettle();
    // 留在播放页显示退回卡片，点「去学第一课」才进课。
    expect(find.byKey(const Key('story-film-fallback')), findsOneWidget);
    expect(find.byKey(const Key('lesson-step-observe')), findsNothing);
    await t.tap(find.byKey(const Key('story-film-fallback-go')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('lesson-step-observe')), findsOneWidget);
  });

  for (final w in [390.0, 360.0]) {
    testWidgets('没有影片地址（宽 ${w.toInt()}）：不在构建期换页、不红屏，显示退回卡片', (t) async {
      t.view.physicalSize = Size(w, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final oldBase = StoryFilmConfig.baseUrl;
      addTearDown(() => StoryFilmConfig.baseUrl = oldBase);
      StoryFilmConfig.baseUrl = '';
      const noAddr = StoryFilm(
        id: 'math-u01',
        title: '视视的第一个故事',
        url: 'films/math-u01.mp4', // 相对地址 + 没配基地址 → 解析不出
        duration: Duration(seconds: 60),
      );
      await t.pumpWidget(_page(noAddr, _Fake()));
      await t.pumpAndSettle();
      // 手机上故事卡在课卡之后，先滚到可见再点。
      // 课卡都带课图缩略图后更高，故事卡可能还没构建出来，所以用 scrollUntilVisible 滚到它。
      await t.scrollUntilVisible(find.byKey(const Key('story-film-card')), 100);
      await t.pumpAndSettle();
      await t.tap(find.text('视视的第一个故事'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('story-film-fallback')), findsOneWidget);
      final go = t.getRect(find.byKey(const Key('story-film-fallback-go')));
      expect(go.left, greaterThanOrEqualTo(0));
      expect(go.right, lessThanOrEqualTo(w));
      // 跳过：回到单元页，不强制进课。
      await t.tap(find.byKey(const Key('story-film-fallback-skip')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('story-film-card')), findsOneWidget);
      expect(find.byKey(const Key('lesson-step-observe')), findsNothing);
    });
  }

  test(
    '目录数据：storyFilm 缺项为 null，有项时片号与地址齐全（与成片清单的对账见 story_film_status_test）',
    () {
      expect(
        mathUnitManifest.every(
          (u) =>
              u.storyFilm == null ||
              (u.storyFilm!.id.isNotEmpty && u.storyFilm!.url.isNotEmpty),
        ),
        isTrue,
      );
      expect(MathCatalogRegistry.current.units, isNotEmpty);
    },
  );
}
