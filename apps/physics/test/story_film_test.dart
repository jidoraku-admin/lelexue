import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/catalog.dart';
import 'package:lelexue_physics/story/story_film_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/story_film/story_film_all.dart';

// PH-IN-31：章页「看故事」。目录有 storyFilm 才有片子；没有或字段不全则为 null（不显示卡片）。
class _FailBackend implements StoryFilmBackend {
  @override
  Future<void> open(Uri uri) async => throw Exception('打不开');
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> seekTo(Duration position) async {}
  @override
  Duration get position => Duration.zero;
  @override
  Duration get duration => Duration.zero;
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

class _OkBackend extends _FailBackend {
  @override
  Future<void> open(Uri uri) async {}
}

void main() {
  final base =
      jsonDecode(File('assets/pep/g8a/data/catalog.json').readAsStringSync())
          as Map<String, dynamic>;

  PhysicsCatalog parseWith(Object? film) {
    final m = jsonDecode(jsonEncode(base)) as Map<String, dynamic>;
    final u = (m['units'] as List).first as Map<String, dynamic>;
    // 目录里第一章已接定稿故事片，先去掉再按用例放入。
    u.remove('storyFilm');
    if (film != null) u['storyFilm'] = film;
    return PhysicsCatalog.parse(jsonEncode(m));
  }

  test('目录没有 storyFilm：不显示', () {
    expect(parseWith(null).units.first.storyFilm, isNull);
  });

  test('字段不全：不抛错，当作没有', () {
    expect(parseWith({'id': 'x'}).units.first.storyFilm, isNull);
  });

  test('字段齐全：读到片名与时长', () {
    final f = parseWith({
      'id': 'ph-ch01',
      'title': '赛道的秘密',
      'url': 'ph/ch01.mp4',
      'durationSec': 90,
    }).units.first.storyFilm;
    expect(f?.title, '赛道的秘密');
    expect(f?.duration, const Duration(seconds: 90));
  });

  Widget host(StoryFilm film, void Function(Object?) onResult,
      {StoryFilmBackendFactory? backend}) =>
      MaterialApp(
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () async => onResult(await Navigator.of(c).push<bool>(
              MaterialPageRoute(
                builder: (_) =>
                    PhysicsStoryFilmPage(film: film, backendFactory: backend),
              ),
            )),
            child: const Text('go'),
          ),
        ),
      );

  testWidgets('有地址但加载失败：原页显示退回卡片，不空白，点按钮去第一课（360 宽）', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Object? result = 'none';
    await tester.pumpWidget(host(
      const StoryFilm(
        id: 'a',
        title: '片',
        url: 'https://example.invalid/a.mp4',
        duration: Duration(seconds: 5),
      ),
      (r) => result = r,
      backend: _FailBackend.new,
    ));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('physics-story-fallback')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
    expect(result, 'none', reason: '不再自动关页');
    // 按钮文字与片尾、课程列表一致，写「去学第 1 节」，不写「去学第一课」。
    expect(find.text('去学第 1 节'), findsOneWidget);
    expect(find.text('去学第一课'), findsNothing);
    await tester.tap(find.byKey(const Key('physics-story-fallback-go')));
    await tester.pumpAndSettle();
    expect(result, true);
  });

  testWidgets('没配影片地址：原页显示退回卡片，不空白（360 宽）', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final old = StoryFilmConfig.baseUrl;
    StoryFilmConfig.baseUrl = '';
    addTearDown(() => StoryFilmConfig.baseUrl = old);
    await tester.pumpWidget(host(
      const StoryFilm(
        id: 'p1',
        title: '赛道的秘密',
        url: 'ph/ch01.mp4',
        duration: Duration(seconds: 60),
      ),
      (_) {},
    ));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('physics-story-fallback')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('正常播放页：看完后的去第一课按钮文字传入「去学第 1 节」', (tester) async {
    await tester.pumpWidget(host(
      const StoryFilm(
        id: 'b',
        title: '片',
        url: 'https://example.invalid/b.mp4',
        duration: Duration(seconds: 5),
      ),
      (_) {},
      backend: _OkBackend.new,
    ));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('physics-story-fallback')), findsNothing);
    final player =
        tester.widget<StoryFilmPlayer>(find.byType(StoryFilmPlayer));
    expect(player.goLessonLabel, physicsStoryGoLessonLabel);
    expect(physicsStoryGoLessonLabel, '去学第 1 节');
  });
}
