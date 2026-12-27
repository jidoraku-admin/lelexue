import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/unit_loader.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:lelexue_english/ui/story_film_page.dart';
import 'package:lelexue_english/ui/story_player_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/story_film/story_film_all.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/unit_without_story_film.dart';

class _FakeBackend implements StoryFilmBackend {
  _FakeBackend({this.failOpen = false});
  final bool failOpen;
  final _ls = <void Function()>[];
  bool played = false;

  @override
  Future<void> open(Uri uri) async {
    if (failOpen) throw Exception('net');
  }

  @override
  Future<void> play() async {
    played = true;
    for (final l in List.of(_ls)) {
      l();
    }
  }

  @override
  Future<void> pause() async {}
  @override
  Future<void> seekTo(Duration position) async {}
  @override
  Duration get position => Duration.zero;
  @override
  Duration get duration => const Duration(seconds: 60);
  @override
  bool get isPlaying => false;
  @override
  bool get isFinished => false;
  @override
  void addListener(void Function() listener) => _ls.add(listener);
  @override
  void removeListener(void Function() listener) => _ls.remove(listener);
  @override
  Future<void> dispose() async {}
}

const _film = StoryFilm(
  id: 'f1',
  title: '小镇故事',
  url: 'https://example.com/f1.mp4',
  duration: Duration(seconds: 60),
);

void main() {
  const path = 'assets/data/pep/unit3.json';

  test('单元数据带 storyFilm 就解析，没有或字段不对为 null', () {
    final json = jsonDecode(File(path).readAsStringSync()) as Map;
    json.remove('storyFilm');
    expect(const UnitLoader().parse(jsonEncode(json)).storyFilm, isNull);
    json['storyFilm'] = {
      'id': 'f1',
      'title': '小镇故事',
      'url': 'https://example.com/f1.mp4',
      'durationSec': 60,
    };
    expect(const UnitLoader().parse(jsonEncode(json)).storyFilm?.id, 'f1');
    json['storyFilm'] = {'id': 'f1'};
    expect(const UnitLoader().parse(jsonEncode(json)).storyFilm, isNull);
  });

  testWidgets('没有片子：单元页不显示看故事卡片', (tester) async {
    SharedPreferences.setMockInitialValues({});
    // 6 个单元都已接片，用测试数据构造「没有片子」：本单元数据去掉 storyFilm，其余照旧。
    expect(const UnitLoader().parse(File(path).readAsStringSync()).storyFilm,
        isNotNull,
        reason: '本单元真实数据带片，去掉后才是「没有片子」');
    final stripped = useUnitWithoutStoryFilm(tester, path);
    expect(const UnitLoader().parse(stripped).storyFilm, isNull,
        reason: '测试数据应已去掉 storyFilm');
    await tester.pumpWidget(
      MaterialApp(home: LessonListPage(assetPath: path)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('story-film-card')), findsNothing);
    expect(find.text('单元进度 0%'), findsOneWidget);
  });

  testWidgets('播放页：进入不自动播放，点跳过返回 true', (tester) async {
    final backend = _FakeBackend();
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () async => result = await Navigator.of(c).push<bool>(
              MaterialPageRoute(
                builder: (_) => StoryFilmPage(
                  film: _film,
                  assetPath: path,
                  backendFactory: () => backend,
                ),
              ),
            ),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(backend.played, isFalse);
    await tester.tap(find.textContaining('跳过'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('播放页：打开失败退回本单元故事分镜（不再是空白开场页）', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        home: StoryFilmPage(
          film: _film,
          assetPath: path,
          backendFactory: () => _FakeBackend(failOpen: true),
        ),
      ),
    );
    // 开场故事有循环计时与动画，不能 pumpAndSettle。
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(StoryPlayerPage), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('EN-T-554：没配影片地址（360 宽）：退回本单元故事分镜，不留空白', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final old = StoryFilmConfig.baseUrl;
    StoryFilmConfig.baseUrl = '';
    addTearDown(() => StoryFilmConfig.baseUrl = old);
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: StoryFilmPage(
          film: const StoryFilm(
            id: 'f2',
            title: '小镇故事',
            url: 'u1_story_v1.mp4',
            duration: Duration(seconds: 60),
          ),
          assetPath: path,
          backendFactory: () => _FakeBackend(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(StoryPlayerPage), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
