import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import 'story_film.dart';
import 'story_film_view.dart';

/// 基于 video_player 的播放后端：网页与手机均走网络地址直接播放，支持 seekTo 拖动。
/// 画面用 VideoPlayer(controller!) 放在 StoryFilmPlayer 上方。
class VideoPlayerStoryFilmBackend
    implements StoryFilmBackend, StoryFilmViewProvider {
  VideoPlayerController? _c;

  /// 监听列表由后端自己保存：页面常在 open 之前就注册（S-78-b），
  /// 此时 controller 还不存在；open 成功后转到 controller 上并通知一次。
  final List<void Function()> _listeners = [];
  bool _disposed = false;

  VideoPlayerController? get controller => _c;

  /// 画面视图：未打开前给空盒子；打开后按片子比例显示。放在 StoryFilmPlayer 上方即可。
  @override
  Widget buildView() {
    final c = _c;
    if (c == null || !c.value.isInitialized) return const SizedBox.shrink();
    return Builder(
      builder: (context) {
        // 宽屏下 16:9 的画面会比屏幕还高，把下面的播放按钮顶出屏幕，看起来「只有画面、不播放」：
        // 画面占满标题栏和控制条（反馈、字幕开关、进度、按钮，约 300）之外的剩余高度，等比居中；
        // 太矮的窗口至少给 160，其余内容可向下滚动。
        final maxH = (MediaQuery.of(context).size.height - 300).clamp(
          160.0,
          double.infinity,
        );
        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxH),
            child: AspectRatio(
              aspectRatio: c.value.aspectRatio,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  VideoPlayer(c),
                  // 点画面任意处：播放 / 暂停（不自动播放，0043）；没在播时盖大播放按钮
                  ValueListenableBuilder<VideoPlayerValue>(
                    valueListenable: c,
                    builder: (_, v, __) {
                      final ended = v.duration > Duration.zero &&
                          v.position >= v.duration;
                      return GestureDetector(
                        key: const Key('storyFilmStartOverlay'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () async {
                          if (v.isPlaying) {
                            await c.pause();
                          } else {
                            if (ended) await c.seekTo(Duration.zero);
                            await c.play();
                          }
                        },
                        child: v.isPlaying
                            ? const SizedBox.expand()
                            // 播放键放在左下角、底部一条渐变，不盖住画面中间的算式与人物。
                            : const Stack(
                                fit: StackFit.expand,
                                children: [
                                  Align(
                                    alignment: Alignment.bottomCenter,
                                    child: FractionallySizedBox(
                                      heightFactor: 0.28,
                                      widthFactor: 1,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.bottomCenter,
                                            end: Alignment.topCenter,
                                            colors: [
                                              Color(0x99000000),
                                              Color(0x00000000),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 12,
                                    bottom: 10,
                                    child: Icon(Icons.play_circle_fill,
                                        size: 52, color: Color(0xFFFFFFFF)),
                                  ),
                                ],
                              ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Future<void> open(Uri uri) async {
    if (_disposed) return;
    final old = _c;
    final c = VideoPlayerController.networkUrl(uri);
    _c = c;
    if (old != null) {
      for (final l in _listeners) {
        old.removeListener(l);
      }
    }
    for (final l in List.of(_listeners)) {
      c.addListener(l);
    }
    await c.initialize(); // 只初始化，不播放（0043）
    if (_disposed) return;
    // 打开成功：让注册过监听的页面重建，画面出现。
    for (final l in List.of(_listeners)) {
      l();
    }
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
  void addListener(void Function() listener) {
    _listeners.add(listener);
    _c?.addListener(listener);
  }

  @override
  void removeListener(void Function() listener) {
    _listeners.remove(listener);
    _c?.removeListener(listener);
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _listeners.clear();
    await _c?.dispose();
  }
}
