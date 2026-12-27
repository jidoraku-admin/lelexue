// S-78-b：英语 StoryFilmPage 注入真实 VideoPlayerStoryFilmBackend（video_player 假平台），
// 页面在 open 之前 addListener，open 成功后页面里要能找到 VideoPlayer。
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/story_film_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/story_film/story_film_all.dart';
// ignore: depend_on_referenced_packages
import 'package:video_player/video_player.dart';
// ignore: depend_on_referenced_packages
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

class _FakeVideoPlatform extends VideoPlayerPlatform {
  final _events = <int, StreamController<VideoEvent>>{};
  var _next = 1;

  @override
  Future<void> init() async {}
  @override
  Future<void> dispose(int playerId) async {}
  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    final id = _next++;
    _events[id] = StreamController<VideoEvent>();
    return id;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) {
    final c = _events[playerId]!;
    scheduleMicrotask(() => c.add(VideoEvent(
        eventType: VideoEventType.initialized,
        duration: const Duration(seconds: 10),
        size: const Size(160, 90))));
    return c.stream;
  }

  @override
  Future<void> setLooping(int playerId, bool looping) async {}
  @override
  Future<void> play(int playerId) async {}
  @override
  Future<void> pause(int playerId) async {}
  @override
  Future<void> setVolume(int playerId, double volume) async {}
  @override
  Future<void> seekTo(int playerId, Duration position) async {}
  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}
  @override
  Future<Duration> getPosition(int playerId) async => Duration.zero;
  @override
  Widget buildViewWithOptions(VideoViewOptions options) =>
      const SizedBox(key: Key('fake-video-surface'));
}

void main() {
  testWidgets('真实后端：open 成功后英语看故事页出现 VideoPlayer（S-78-b）', (t) async {
    VideoPlayerPlatform.instance = _FakeVideoPlatform();
    const film = StoryFilm(
      id: 'f1',
      title: '小镇故事',
      url: 'https://example.com/f1.mp4',
      duration: Duration(seconds: 10),
    );
    await t.pumpWidget(MaterialApp(
      home: StoryFilmPage(
        film: film,
        assetPath: 'assets/data/pep/unit1.json',
        backendFactory: () => VideoPlayerStoryFilmBackend(),
      ),
    ));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(VideoPlayer), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
