import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/unit_manifest.dart';
import 'package:lelexue_chemistry/slices/unit_story_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/story_film/story_film.dart';
import 'package:shared/story_film/story_film_widgets.dart';

// C-IN-28：单元页「看故事」入口。
const _withFilm =
    '{"units":[{"unit":1,"title":"t","questionSets":[],'
    '"storyFilm":{"id":"c1","title":"氧气的故事","url":"https://x.test/c1.mp4",'
    '"durationSec":60}}]}';
const _badFilm =
    '{"units":[{"unit":1,"title":"t","questionSets":[],'
    '"storyFilm":{"id":"c1"}}]}';
const _noFilm = '{"units":[{"unit":1,"title":"t","questionSets":[]}]}';

class _FakeBackend implements StoryFilmBackend {
  _FakeBackend({this.failOpen = false});
  final bool failOpen;
  bool played = false;
  @override
  Future<void> open(Uri uri) async {
    if (failOpen) throw Exception('load failed');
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
  Duration get duration => const Duration(seconds: 60);
  @override
  bool get isPlaying => played;
  @override
  bool get isFinished => false;
  @override
  void addListener(void Function() listener) {}
  @override
  void removeListener(void Function() listener) {}
  @override
  Future<void> dispose() async {}
}

const _film = StoryFilm(
  id: 'c1',
  title: '氧气的故事',
  url: 'https://x.test/c1.mp4',
  duration: Duration(seconds: 60),
);

Widget _host(Widget Function(BuildContext) page) => MaterialApp(
  home: Builder(
    builder: (ctx) => Scaffold(
      body: TextButton(
        onPressed: () =>
            Navigator.of(ctx).push(MaterialPageRoute(builder: (c) => page(c))),
        child: const Text('go'),
      ),
    ),
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => chemistryStoryFilmBackendOverride = null);

  test('清单读到 storyFilm；缺失或字段不对时为 null', () {
    expect(parseUnitManifest(_withFilm).single.storyFilm?.title, '氧气的故事');
    expect(parseUnitManifest(_badFilm).single.storyFilm, isNull);
    expect(parseUnitManifest(_noFilm).single.storyFilm, isNull);
  });

  test('现有清单不含片子时卡片不显示', () async {
    final m = await loadUnitManifest(rootBundle);
    expect(
      m.every((u) => u.storyFilm == null || u.storyFilm!.id.isNotEmpty),
      isTrue,
    );
  });

  testWidgets('卡片：没有片子不占位', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: StoryFilmCard(film: null, onOpen: () {})),
    );
    expect(find.text('看故事'), findsNothing);
  });

  testWidgets('故事页不自动播放，可跳过回单元页', (tester) async {
    final fake = _FakeBackend();
    chemistryStoryFilmBackendOverride = () => fake;
    await tester.pumpWidget(_host((_) => const UnitStoryPage(film: _film)));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(fake.played, isFalse);
    expect(find.text('跳过'), findsOneWidget);
    await tester.tap(find.text('跳过'));
    await tester.pumpAndSettle();
    expect(find.text('go'), findsOneWidget);
  });

  testWidgets('看完的去学按钮写「去学课题1」，和片尾一致', (tester) async {
    chemistryStoryFilmBackendOverride = () => _FakeBackend();
    await tester.pumpWidget(_host((_) => const UnitStoryPage(film: _film)));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<StoryFilmPlayer>(find.byType(StoryFilmPlayer))
          .goLessonLabel,
      chemistryStoryGoLessonLabel,
    );
    expect(chemistryStoryGoLessonLabel, '去学课题1');
  });

  testWidgets('有地址但加载失败：原页显示退回卡片，不空白（360 宽）', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    chemistryStoryFilmBackendOverride = () => _FakeBackend(failOpen: true);
    await tester.pumpWidget(_host((_) => const UnitStoryPage(film: _film)));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chem-story-fallback')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
    expect(find.text('去学课题1'), findsOneWidget);
    expect(find.text('去学第一课'), findsNothing);
    await tester.tap(find.byKey(const Key('chem-story-fallback-go')));
    await tester.pumpAndSettle();
    expect(find.text('go'), findsOneWidget);
  });

  testWidgets('没配影片地址：原页显示退回卡片，不空白（360 宽）', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final old = StoryFilmConfig.baseUrl;
    StoryFilmConfig.baseUrl = '';
    addTearDown(() => StoryFilmConfig.baseUrl = old);
    const rel = StoryFilm(
      id: 'c1',
      title: '氧气的故事',
      url: 'c1.mp4',
      duration: Duration(seconds: 60),
    );
    await tester.pumpWidget(_host((_) => const UnitStoryPage(film: rel)));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chem-story-fallback')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
