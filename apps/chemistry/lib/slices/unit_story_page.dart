import 'package:shared/feedback/feedback.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/story_film/story_film.dart';
import 'package:shared/story_film/story_film_video_backend.dart';
import 'package:shared/story_film/story_film_widgets.dart';
import 'package:shared/widgets/widgets.dart';

import 'report_entry.dart';

/// 测试用：替换播放后端；默认走 video_player。
StoryFilmBackendFactory? chemistryStoryFilmBackendOverride;

/// 看完和退回卡片上的去学按钮：化学单元第一课叫「课题1」，和片尾、单元列表的叫法一致。
const chemistryStoryGoLessonLabel = '去学课题1';

/// 单元故事片页（C-IN-28）：不自动播放、可跳过；看完或跳过回单元页（第一课就在下面）；
/// 没有地址或加载失败时留在原页显示退回卡片，点按钮回单元页进入学习。
class UnitStoryPage extends StatefulWidget {
  const UnitStoryPage({super.key, required this.film});
  final StoryFilm film;

  @override
  State<UnitStoryPage> createState() => _UnitStoryPageState();
}

class _UnitStoryPageState extends State<UnitStoryPage> {
  VideoPlayerStoryFilmBackend? _video;
  bool _left = false;
  bool _failed = false;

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
    return LessonScaffold(
      subject: 'chemistry',
      title: widget.film.title,
      report: ChemReportButton(
        targetId: widget.film.id,
        kind: FeedbackTargetKind.video,
        sceneId: 'story',
      ),
      phase: 0,
      showPhases: false,
      onClose: _leave,
      body: SingleChildScrollView(
        child: Column(
          children: [
            if (_video != null) _video!.buildView(),
            if (_failed)
              Padding(
                padding: const EdgeInsets.all(12),
                child: LxCard(
                  key: const Key('chem-story-fallback'),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Text(
                        '「${widget.film.title}」暂时看不了，直接去学吧。',
                        style: const TextStyle(
                          fontSize: 18,
                          color: LxColors.text,
                        ),
                      ),
                      const SizedBox(height: 12),
                      LxButton.primary(
                        key: const Key('chem-story-fallback-go'),
                        label: chemistryStoryGoLessonLabel,
                        onPressed: _leave,
                      ),
                    ],
                  ),
                ),
              )
            else
              StoryFilmPlayer(
                film: widget.film,
                backendFactory: _make,
                goLessonLabel: chemistryStoryGoLessonLabel,
                onFinishedGoLesson: _leave,
                onSkip: _leave,
                // 没地址、不可达、加载失败：留在原页显示退回卡片，不空白、不自动关页。
                onFallback: () =>
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) setState(() => _failed = true);
                    }),
              ),
          ],
        ),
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
