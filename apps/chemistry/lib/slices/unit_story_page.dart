import 'package:material_ui/material_ui.dart';
import 'package:shared/story_film/story_film.dart';
import 'package:shared/story_film/story_film_video_backend.dart';
import 'package:shared/story_film/story_film_widgets.dart';
import 'package:shared/widgets/widgets.dart';

/// 测试用：替换播放后端；默认走 video_player。
StoryFilmBackendFactory? chemistryStoryFilmBackendOverride;

/// 单元故事片页（C-IN-28）：不自动播放、可跳过；看完或跳过回单元页（第一课就在下面）；
/// 加载失败时直接回单元页进入学习。
class UnitStoryPage extends StatefulWidget {
  const UnitStoryPage({super.key, required this.film});
  final StoryFilm film;

  @override
  State<UnitStoryPage> createState() => _UnitStoryPageState();
}

class _UnitStoryPageState extends State<UnitStoryPage> {
  VideoPlayerStoryFilmBackend? _video;
  bool _left = false;

  StoryFilmBackend _make() {
    final o = chemistryStoryFilmBackendOverride;
    if (o != null) return o();
    final v = _video = VideoPlayerStoryFilmBackend();
    return _ViewRefreshBackend(v, () {
      if (mounted) setState(() {});
    });
  }

  void _leave() {
    if (_left || !mounted) return;
    _left = true;
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LxColors.background,
      appBar: AppBar(
        title: Text(
          widget.film.title,
          style: const TextStyle(
              fontWeight: FontWeight.w800, color: LxColors.text),
        ),
        backgroundColor: LxColors.background,
        surfaceTintColor: LxColors.background,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: LxIconButton(
          icon: Icons.arrow_back_rounded,
          tooltip: '返回',
          onPressed: _leave,
        ),
      ),
      body: SingleChildScrollView(
        child: Column(children: [
          if (_video != null) _video!.buildView(),
          StoryFilmPlayer(
            film: widget.film,
            backendFactory: _make,
            onFinishedGoLesson: _leave,
            onSkip: _leave,
            onFallback: () =>
                WidgetsBinding.instance.addPostFrameCallback((_) => _leave()),
          ),
        ]),
      ),
    );
  }
}

/// 打开成功后通知页面刷新，让画面视图显示出来；其余全部转给真实后端。
class _ViewRefreshBackend implements StoryFilmBackend {
  _ViewRefreshBackend(this._inner, this._onOpened);
  final StoryFilmBackend _inner;
  final VoidCallback _onOpened;

  @override
  Future<void> open(Uri uri) async {
    await _inner.open(uri);
    _onOpened();
  }

  @override
  Future<void> play() => _inner.play();
  @override
  Future<void> pause() => _inner.pause();
  @override
  Future<void> seekTo(Duration position) => _inner.seekTo(position);
  @override
  Duration get position => _inner.position;
  @override
  Duration get duration => _inner.duration;
  @override
  bool get isPlaying => _inner.isPlaying;
  @override
  bool get isFinished => _inner.isFinished;
  @override
  void addListener(void Function() listener) => _inner.addListener(listener);
  @override
  void removeListener(void Function() listener) =>
      _inner.removeListener(listener);
  @override
  Future<void> dispose() => _inner.dispose();
}
