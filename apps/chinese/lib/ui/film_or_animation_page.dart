// 课内「看动画」入口（CH-196）：本课有已定稿讲解片且片子地址能打开时，看讲解片；
// 地址没配好、片子没放行或打开失败时，退回原来的概念动画，学生点进去不会是空的。
// 地址配好后自动切到讲解片，不用改代码。

import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'package:shared/story_film/story_film_all.dart'
    show StoryFilmBackendFactory, StoryFilmConfig;
import 'package:shared/widgets/widgets.dart' show LessonScaffold;

import '../data/concept_animations.dart';
import '../feedback_entry.dart';
import 'concept_animation_page.dart';

class FilmOrAnimationPage extends StatefulWidget {
  const FilmOrAnimationPage({
    super.key,
    required this.film,
    required this.animation,
    required this.backendFactory,
    this.onTryIt,
  });

  /// 本课讲解片；没有定稿片时为 null。
  final ExplainLesson? film;
  final ConceptAnimation animation;
  final StoryFilmBackendFactory backendFactory;
  final VoidCallback? onTryIt;

  @override
  State<FilmOrAnimationPage> createState() => _FilmOrAnimationPageState();
}

class _FilmOrAnimationPageState extends State<FilmOrAnimationPage> {
  /// null：正在确认片子能不能打开；true：放讲解片；false：放概念动画。
  bool? _useFilm;

  @override
  void initState() {
    super.initState();
    _probe();
  }

  Future<void> _probe() async {
    final clip = widget.film?.playableClip;
    final uri = clip == null ? null : StoryFilmConfig.resolve(clip.videoPath);
    if (uri == null) {
      _useFilm = false;
      return;
    }
    try {
      final b = widget.backendFactory();
      try {
        await b.open(uri); // 只试打开，不播放
      } finally {
        await b.dispose();
      }
      if (mounted) setState(() => _useFilm = true);
    } catch (_) {
      if (mounted) setState(() => _useFilm = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final use = _useFilm;
    if (use == false) {
      return ConceptAnimationPage(
        animation: widget.animation,
        onTryIt: widget.onTryIt,
      );
    }
    final film = widget.film;
    return LessonScaffold(
      subject: 'chinese',
      title: film?.title ?? widget.animation.title,
      phase: 0,
      onClose: () => Navigator.of(context).maybePop(),
      report: chineseReportButton(
        targetId: film?.lessonId ?? '',
        kind: FeedbackTargetKind.video,
      ),
      body: use == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  ExplainPlayer(
                    key: const ValueKey('lesson-film-player'),
                    lesson: film!,
                    backendFactory: widget.backendFactory,
                  ),
                  if (widget.onTryIt != null) ...[
                    const SizedBox(height: 16),
                    FilledButton(
                      key: const ValueKey('film-try-it'),
                      onPressed: widget.onTryIt,
                      child: const Text('去试试'),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
