// 单元级讲解片播放页（决定 0095）：导读、园地、习作等不属于某一课的整部片。
// 与课内「学」里的讲解片用同一个共通播放器；点进来才播放，不自动播放。

import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'package:shared/story_film/story_film_all.dart'
    show StoryFilmBackendFactory;
import 'package:shared/widgets/widgets.dart' show LessonScaffold;

import '../feedback_entry.dart';

class UnitExplainPage extends StatelessWidget {
  const UnitExplainPage({
    super.key,
    required this.lesson,
    required this.backendFactory,
  });

  final ExplainLesson lesson;
  final StoryFilmBackendFactory backendFactory;

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'chinese',
      title: lesson.title,
      phase: 0,
      onClose: () => Navigator.of(context).maybePop(),
      report: chineseReportButton(
        targetId: lesson.lessonId,
        kind: FeedbackTargetKind.video,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ExplainPlayer(
          key: const ValueKey('unit-explain-player'),
          lesson: lesson,
          backendFactory: backendFactory,
        ),
      ),
    );
  }
}
