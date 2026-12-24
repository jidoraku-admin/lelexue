// 单元「看故事」播放页（CH-78，S-59-f 播放组件）。
// 点卡片才进入，进入后也要点「播放」才开始（0043：不自动播放）；可暂停、跳过、重看。
// 加载失败时直接退回学习（不锁课）。

import 'dart:async';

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
  });

  final StoryFilm film;
  final StoryFilmBackendFactory backendFactory;

  /// 看完点「去学第一课」、点「跳过」或加载失败时调用；调用前本页已关闭。
  final VoidCallback onGoLesson;

  @override
  State<UnitStoryFilmPage> createState() => _UnitStoryFilmPageState();
}

class _UnitStoryFilmPageState extends State<UnitStoryFilmPage> {
  late final StoryFilmBackend _backend = widget.backendFactory();
  bool _left = false;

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
      body: Column(
        children: [
          if (b is VideoPlayerStoryFilmBackend)
            StreamBuilder<int>(
              stream: Stream.periodic(
                const Duration(milliseconds: 250),
                (i) => i,
              ),
              builder: (_, _) => b.buildView(),
            ),
          Expanded(
            child: SingleChildScrollView(
              child: StoryFilmPlayer(
                key: const ValueKey('unit-story-film-player'),
                film: widget.film,
                backendFactory: () => b,
                onFinishedGoLesson: _leave,
                onSkip: _leave,
                // 加载失败：直接进入学习，不卡住。
                onFallback: () => scheduleMicrotask(_leave),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
