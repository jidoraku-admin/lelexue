// S-78-b：页面常在 open 之前 addListener，后端必须在 open 成功后转给 controller 并通知一次。
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/story_film/story_film_all.dart';
import 'package:video_player/video_player.dart';
// ignore: depend_on_referenced_packages
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

/// video_player 假平台：create 即返回，初始化事件在订阅时发出。
class FakeVideoPlatform extends VideoPlayerPlatform {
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
  setUp(() => VideoPlayerPlatform.instance = FakeVideoPlatform());

  test('先 addListener 再 open：open 完成后至少通知一次，之后位置变化继续通知', () async {
    final b = VideoPlayerStoryFilmBackend();
    var n = 0;
    b.addListener(() => n++);
    await b.open(Uri.parse('https://example.com/a.mp4'));
    expect(n, greaterThanOrEqualTo(1));
    final after = n;
    b.controller!.value =
        b.controller!.value.copyWith(position: const Duration(seconds: 2));
    expect(n, greaterThan(after));
    await b.dispose();
  });

  test('removeListener 后不再通知，open 前后移除都安全', () async {
    final b = VideoPlayerStoryFilmBackend();
    var n = 0;
    void l() => n++;
    b.addListener(l);
    b.removeListener(l);
    await b.open(Uri.parse('https://example.com/a.mp4'));
    expect(n, 0);
    b.controller!.value =
        b.controller!.value.copyWith(position: const Duration(seconds: 1));
    expect(n, 0);
    b.removeListener(l);
    await b.dispose();
  });

  test('open 之后注册的监听照常收到通知', () async {
    final b = VideoPlayerStoryFilmBackend();
    await b.open(Uri.parse('https://example.com/a.mp4'));
    var n = 0;
    b.addListener(() => n++);
    b.controller!.value =
        b.controller!.value.copyWith(position: const Duration(seconds: 1));
    expect(n, 1);
    await b.dispose();
  });

  test('未 open 就 dispose 不抛错', () async {
    final b = VideoPlayerStoryFilmBackend();
    b.addListener(() {});
    await b.dispose();
    await b.dispose();
  });

  testWidgets('open 完成后 buildView 出 VideoPlayer', (t) async {
    final b = VideoPlayerStoryFilmBackend();
    await t.runAsync(() => b.open(Uri.parse('https://example.com/a.mp4')));
    await t.pumpWidget(
        Directionality(textDirection: TextDirection.ltr, child: b.buildView()));
    expect(find.byType(VideoPlayer), findsOneWidget);
    await t.runAsync(b.dispose);
  });
}
