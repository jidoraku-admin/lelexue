// MA-53：单元「看故事」播放页（S-59-f 播放组件接入，0043：不自动播放、可跳过、失败不挡学习）。
import 'package:material_ui/material_ui.dart';
import 'package:shared/story_film/story_film_all.dart';

import '../feedback/math_feedback.dart';

/// 带画面视图的后端：打开成功后通知页面重绘，让视频画面显示出来。
class _ViewBackend extends VideoPlayerStoryFilmBackend {
  _ViewBackend(this.onOpened);
  final VoidCallback onOpened;

  @override
  Future<void> open(Uri uri) async {
    await super.open(uri);
    onOpened();
  }
}

/// 播放页：看完点「去学第一课」→ [onFinishedGoLesson]；加载失败 → [onFallback]（直接进入学习）；
/// 「跳过」→ [onSkip]。[backendFactory] 为空时用 video_player（测试可注入假后端）。
class MathStoryFilmPage extends StatefulWidget {
  const MathStoryFilmPage({
    super.key,
    required this.film,
    required this.onFinishedGoLesson,
    required this.onFallback,
    required this.onSkip,
    this.backendFactory,
    this.unitNo,
  });

  final StoryFilm film;
  final int? unitNo;
  final StoryFilmBackendFactory? backendFactory;
  final VoidCallback onFinishedGoLesson;
  final VoidCallback onFallback;
  final VoidCallback onSkip;

  @override
  State<MathStoryFilmPage> createState() => _MathStoryFilmPageState();
}

class _MathStoryFilmPageState extends State<MathStoryFilmPage> {
  _ViewBackend? _view;
  bool _done = false;

  // 同一次离开只触发一次，避免失败回调与按钮重复进入课页。
  VoidCallback _once(VoidCallback f) => () {
    if (_done) return;
    _done = true;
    f();
  };

  StoryFilmBackend _make() {
    final f = widget.backendFactory;
    if (f != null) return f();
    final b = _ViewBackend(() {
      if (mounted) setState(() {});
    });
    _view = b;
    return b;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.film.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (_view != null)
              KeyedSubtree(
                key: const Key('story-film-view'),
                child: _view!.buildView(),
              ),
            StoryFilmPlayer(
              film: widget.film,
              backendFactory: _make,
              goLessonLabel: '去学第一课',
              feedback: MathFeedback.forFilm(
                filmId: widget.film.id,
                unit: widget.unitNo,
              ),
              onFinishedGoLesson: _once(widget.onFinishedGoLesson),
              onFallback: _once(widget.onFallback),
              onSkip: _once(widget.onSkip),
            ),
          ],
        ),
      ),
    );
  }
}
