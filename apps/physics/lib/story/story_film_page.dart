// 章页「看故事」播放页（PH-IN-31，S-59-f）：不自动播放，可暂停、拖动、重看、跳过。
// 结果：pop(true)＝看完、跳过或在退回卡片上点「去学第 1 节」，去第一课；pop(false)＝返回。
// 没配影片地址、地址不可达或加载失败：留在本页显示退回卡片，不空白、不自动关页。
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart';
import 'package:shared/story_film/story_film_all.dart';

import '../feedback_entry.dart';

/// 去第一课按钮的文字：与片尾一句、课程列表「第 {n} 节」叫法一致（各章第一节都是第 1 节）。
const physicsStoryGoLessonLabel = '去学第 1 节';

class PhysicsStoryFilmPage extends StatefulWidget {
  const PhysicsStoryFilmPage({
    super.key,
    required this.film,
    this.backendFactory,
    this.points = const [],
    this.art,
  });

  /// 本章要点（片子放不了时在退回卡片下面显示，页面不留大片空白）。
  final List<String> points;

  /// 本章场景图（可空）。
  final Widget? art;

  final StoryFilm film;

  /// 测试注入假后端；缺省用 video_player。
  final StoryFilmBackendFactory? backendFactory;

  @override
  State<PhysicsStoryFilmPage> createState() => _PhysicsStoryFilmPageState();
}

class _PhysicsStoryFilmPageState extends State<PhysicsStoryFilmPage> {
  VideoPlayerStoryFilmBackend? _video;
  bool _failed = false;
  int _attempt = 0;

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
      phase: 0,
      showPhases: false, // 故事片不属于学/练/闯任何一环，不画药丸条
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
            if (_failed)
              Padding(
                padding: const EdgeInsets.all(12),
                child: LxCard(
                  key: const Key('physics-story-fallback'),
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
                        key: const Key('physics-story-fallback-go'),
                        label: physicsStoryGoLessonLabel,
                        onPressed: () => _close(true),
                      ),
                      const SizedBox(height: 8),
                      LxButton.secondary(
                        key: const Key('physics-story-retry'),
                        label: '重试',
                        onPressed: () => setState(() {
                          _failed = false;
                          _attempt++;
                        }),
                      ),
                    ],
                  ),
                ),
              )
            else
              StoryFilmPlayer(
                key: ValueKey('story-$_attempt'),
                film: widget.film,
                backendFactory: _make,
                goLessonLabel: physicsStoryGoLessonLabel,
                onFinishedGoLesson: () => _close(true),
                onSkip: () => _close(true),
                // 没地址、不可达、加载失败：留在原页显示退回卡片。
                onFallback: () =>
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) setState(() => _failed = true);
                    }),
              ),
            if (_failed && (widget.points.isNotEmpty || widget.art != null))
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                child: LxCard(
                  key: const Key('physics-story-points'),
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.points.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '本章要点',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: LxColors.text,
                                ),
                              ),
                              const SizedBox(height: 8),
                              for (final p in widget.points)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 3,
                                  ),
                                  child: Text(
                                    '• $p',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      height: 1.45,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      // 场景图放在要点下面并限高，要点不被图挤出首屏。
                      if (widget.art != null)
                        SizedBox(height: 180, child: widget.art),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
