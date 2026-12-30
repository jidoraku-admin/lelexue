// MA-53：单元「看故事」播放页（S-59-f 播放组件接入，0043：不自动播放、可跳过、失败不挡学习）。
import 'package:material_ui/material_ui.dart';
import 'package:shared/story_film/story_film_all.dart';
import 'package:shared/widgets/widgets.dart' show LxButton, LxCard, LxColors;

import '../feedback/math_feedback.dart';
import '../layout/math_layout.dart';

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

/// 播放页：看完点「去学第一课」→ [onFinishedGoLesson]；没有地址或加载失败 → 留在本页显示退回卡片，
/// 点卡片上的「去学第一课」才进课（[onFallback]；不在构建期换页，不空白不红屏）；「跳过」→ [onSkip]。[backendFactory] 为空时用 video_player（测试可注入假后端）。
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
  bool _failed = false;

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
      appBar: AppBar(
        leading: const MathBackButton(),
        title: Text(widget.film.title),
      ),
      // MA-300：宽屏上限宽居中，播放/重看/跳过不再拉成 1870 宽的长条。
      body: MathContentWidth(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              if (_view != null)
                KeyedSubtree(
                  key: const Key('story-film-view'),
                  child: _view!.buildView(),
                ),
              if (_failed)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: LxCard(
                    key: const Key('story-film-fallback'),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Icon(Icons.menu_book, size: 48),
                        const SizedBox(height: 8),
                        Text(
                          '「${widget.film.title}」暂时看不了，直接去学吧。',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            color: LxColors.text,
                          ),
                        ),
                        const SizedBox(height: 12),
                        LxButton.primary(
                          key: const Key('story-film-fallback-go'),
                          label: '去学第一课',
                          onPressed: _once(widget.onFallback),
                        ),
                        const SizedBox(height: 8),
                        LxButton.secondary(
                          key: const Key('story-film-fallback-skip'),
                          label: '跳过',
                          onPressed: _once(widget.onSkip),
                        ),
                      ],
                    ),
                  ),
                )
              else
                StoryFilmPlayer(
                  film: widget.film,
                  backendFactory: _make,
                  goLessonLabel: '去学第一课',
                  feedback: MathFeedback.forFilm(
                    filmId: widget.film.id,
                    unit: widget.unitNo,
                  ),
                  onFinishedGoLesson: _once(widget.onFinishedGoLesson),
                  // 没地址、不可达、加载失败：回调可能发生在构建期，等本帧结束再改状态。
                  onFallback: () =>
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) setState(() => _failed = true);
                      }),
                  onSkip: _once(widget.onSkip),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
