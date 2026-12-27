// 单元「看故事」播放页（CH-78，S-59-f 播放组件）。
// 点卡片才进入，进入后也要点「播放」才开始（0043：不自动播放）；可暂停、跳过、重看。
// 加载失败（打不开、地址未配置）：留在本页显示退回卡片，点「去学第一课」才进课（CH-200）。

import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'package:shared/story_film/story_film_all.dart';

import 'package:shared/widgets/widgets.dart' show LessonScaffold;

import '../feedback_entry.dart';

class UnitStoryFilmPage extends StatefulWidget {
  const UnitStoryFilmPage({
    super.key,
    required this.film,
    required this.backendFactory,
    required this.onGoLesson,
    this.goLessonLabel = '去学第一课',
  });

  final StoryFilm film;
  final StoryFilmBackendFactory backendFactory;

  /// 看完点「去学第一课」、点「跳过」或加载失败时调用；调用前本页已关闭。
  final VoidCallback onGoLesson;

  /// 去第一课按钮的文字，与片尾一句、课程列表叫法一致（写实际课号，如「去学第 14 课」）。
  final String goLessonLabel;

  @override
  State<UnitStoryFilmPage> createState() => _UnitStoryFilmPageState();
}

class _UnitStoryFilmPageState extends State<UnitStoryFilmPage> {
  late final StoryFilmBackend _backend = widget.backendFactory();
  bool _left = false;
  bool _fellBack = false;

  /// 播放组件可能在构建期调用；等本帧画完再显示退回卡片，不改导航。
  void _onFallback() {
    if (_fellBack) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _fellBack) return;
      setState(() => _fellBack = true);
    });
  }

  void _leave() {
    if (_left || !mounted) return;
    _left = true;
    Navigator.of(context).pop();
    widget.onGoLesson();
  }

  @override
  Widget build(BuildContext context) {
    final b = _backend;
    return LessonScaffold(
      subject: 'chinese',
      title: widget.film.title,
      phase: 0,
      onClose: _leave,
      report: chineseReportButton(
        targetId: widget.film.id,
        kind: FeedbackTargetKind.video,
      ),
      body: LayoutBuilder(
        builder: (context, box) => Column(
          children: [
            // 画面最多占可用高度一半（CH-202）：矮窗口里下方控件区始终可见。
            if (!_fellBack && b is VideoPlayerStoryFilmBackend)
              ConstrainedBox(
                key: const ValueKey('unit-story-film-view-box'),
                constraints: BoxConstraints(maxHeight: box.maxHeight * 0.5),
                child: Center(
                  child: StreamBuilder<int>(
                    stream: Stream.periodic(
                      const Duration(milliseconds: 250),
                      (i) => i,
                    ),
                    builder: (_, _) => b.buildView(),
                  ),
                ),
              ),
            if (_fellBack)
              Expanded(
                child: _FallbackCard(
                  film: widget.film,
                  goLabel: widget.goLessonLabel,
                  onGo: _leave,
                ),
              )
            else
              Expanded(
                child: SingleChildScrollView(
                  child: StoryFilmPlayer(
                    key: const ValueKey('unit-story-film-player'),
                    film: widget.film,
                    backendFactory: () => b,
                    goLessonLabel: widget.goLessonLabel,
                    onFinishedGoLesson: _leave,
                    onSkip: _leave,
                    onFallback: _onFallback,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FallbackCard extends StatelessWidget {
  const _FallbackCard({
    required this.film,
    required this.goLabel,
    required this.onGo,
  });
  final StoryFilm film;
  final String goLabel;
  final VoidCallback onGo;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          key: const ValueKey('unit-story-film-fallback'),
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.movie_outlined, size: 56),
            const SizedBox(height: 12),
            Text('本单元故事：《${film.title}》', textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text('故事片暂时打不开，先$goLabel吧。', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onGo, child: Text(goLabel)),
          ],
        ),
      ),
    );
  }
}
