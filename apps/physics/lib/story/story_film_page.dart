// 章页「看故事」播放页（PH-IN-31，S-59-f）：不自动播放，可暂停、拖动、重看、跳过。
// 结果：pop(true)＝看完或跳过，去第一课；pop(false)＝加载失败或返回（原故事仍在各关卡里）。
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart';
import 'package:shared/story_film/story_film_all.dart';

import '../feedback_entry.dart';

class PhysicsStoryFilmPage extends StatefulWidget {
  const PhysicsStoryFilmPage({
    super.key,
    required this.film,
    this.backendFactory,
  });

  final StoryFilm film;

  /// 测试注入假后端；缺省用 video_player。
  final StoryFilmBackendFactory? backendFactory;

  @override
  State<PhysicsStoryFilmPage> createState() => _PhysicsStoryFilmPageState();
}

class _PhysicsStoryFilmPageState extends State<PhysicsStoryFilmPage> {
  VideoPlayerStoryFilmBackend? _video;

  StoryFilmBackend _make() {
    final f = widget.backendFactory;
    if (f != null) return f();
    final v = VideoPlayerStoryFilmBackend();
    v.addListener(() {
      if (mounted) setState(() {});
    });
    return _video = v;
  }

  void _close(bool goLesson) {
    if (mounted) Navigator.of(context).pop(goLesson);
  }

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'physics',
      title: widget.film.title,
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: widget.film.id,
        kind: FeedbackTargetKind.video,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (_video != null) _video!.buildView(),
            StoryFilmPlayer(
              film: widget.film,
              backendFactory: _make,
              onFinishedGoLesson: () => _close(true),
              onSkip: () => _close(true),
              onFallback: () => _close(false),
            ),
          ],
        ),
      ),
    );
  }
}
