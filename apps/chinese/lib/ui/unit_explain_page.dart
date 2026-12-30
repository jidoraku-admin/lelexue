// 单元级讲解片播放页（决定 0095）：导读、园地、习作等不属于某一课的整部片。
// 与课内「学」里的讲解片用同一个共通播放器；点进来才播放，不自动播放。

import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'package:shared/story_film/story_film_all.dart'
    show StoryFilmBackendFactory;
import 'package:shared/widgets/widgets.dart' show LessonScaffold;

import '../feedback_entry.dart';

/// 标题栏只放得下约 5 个字（后面还有「· 学」），手机上长标题会被截成省略号：
/// 去掉「第N单元」前缀，「口语交际」「习作园地」缩写；全名仍在页内正文标题里。
String unitExplainHeaderTitle(String title) {
  final t = title
      .replaceFirst(RegExp(r'^第[一二三四五六七八九十]+单元'), '')
      .replaceAll('口语交际', '口语')
      .replaceAll('习作园地', '习作');
  return t.isEmpty ? title : t;
}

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
      title: unitExplainHeaderTitle(lesson.title),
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
