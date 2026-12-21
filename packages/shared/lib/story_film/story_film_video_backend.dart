import 'package:video_player/video_player.dart';

import 'story_film.dart';

/// 基于 video_player 的播放后端：网页与手机均走网络地址直接播放，支持 seekTo 拖动。
/// 画面用 VideoPlayer(controller!) 放在 StoryFilmPlayer 上方。
class VideoPlayerStoryFilmBackend implements StoryFilmBackend {
  VideoPlayerController? _c;

  VideoPlayerController? get controller => _c;

  @override
  Future<void> open(Uri uri) async {
    final c = VideoPlayerController.networkUrl(uri);
    _c = c;
    await c.initialize(); // 只初始化，不播放（0043）
  }

  @override
  Future<void> play() => _c!.play();
  @override
  Future<void> pause() => _c!.pause();
  @override
  Future<void> seekTo(Duration position) => _c!.seekTo(position);
  @override
  Duration get position => _c?.value.position ?? Duration.zero;
  @override
  Duration get duration => _c?.value.duration ?? Duration.zero;
  @override
  bool get isPlaying => _c?.value.isPlaying ?? false;
  @override
  bool get isFinished {
    final v = _c?.value;
    return v != null &&
        v.isInitialized &&
        v.duration > Duration.zero &&
        v.position >= v.duration;
  }

  @override
  void addListener(void Function() listener) => _c?.addListener(listener);
  @override
  void removeListener(void Function() listener) =>
      _c?.removeListener(listener);

  @override
  Future<void> dispose() async => _c?.dispose();
}
