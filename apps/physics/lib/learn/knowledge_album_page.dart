// 知识卡册（PH-IN-15）：每节学完得一张要点卡；集齐本章卡开放章 Boss。
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart';
import 'package:shared/widgets/widgets.dart';

import '../core/lessons.dart';
import '../feedback_entry.dart';
import 'learn_data.dart';
import 'learn_texts.dart';

/// 某章是否集齐：该章有学习数据的节全部学完（无学习数据的章不设此条件）。
bool chapterCardsComplete(
  int chapter,
  Map<String, LearnLesson> data,
  bool Function(String lessonKey) learned,
) {
  for (var l = 1; l <= physicsLessons[chapter]!.length; l++) {
    final k = lessonKey(chapter, l);
    if (data.containsKey(k) && !learned(k)) return false;
  }
  return true;
}

class KnowledgeAlbumPage extends StatelessWidget {
  const KnowledgeAlbumPage({
    super.key,
    required this.data,
    required this.learned,
    this.texts,
  });

  /// 界面文案；为空则读取 learn/ui.json。
  final LearnTexts? texts;

  final Map<String, LearnLesson> data;
  final bool Function(String lessonKey) learned;

  @override
  Widget build(BuildContext context) {
    final t = texts;
    if (t != null) return _page(context, t);
    return FutureBuilder<LearnTexts>(
      future: loadLearnTexts(),
      builder: (context, snap) => snap.hasData
          ? _page(context, snap.data!)
          : LessonScaffold(
              subject: 'physics',
              title: '',
              phase: 1,
              onClose: () => Navigator.of(context).maybePop(),
              body: Center(
                child: snap.hasError
                    ? const Icon(Icons.error_outline)
                    : const CircularProgressIndicator(),
              ),
            ),
    );
  }

  Widget _page(BuildContext context, LearnTexts tx) {
    final cards = <Widget>[];
    for (final e in physicsLessons.entries) {
      for (var l = 1; l <= e.value.length; l++) {
        final k = lessonKey(e.key, l);
        final lesson = data[k];
        if (lesson == null) continue;
        cards.add(
          LxCard(
            key: Key('album-card-$k'),
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lessonTitle(e.key, l),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                if (learned(k))
                  for (final p in lesson.keyPoints) Text('• $p')
                else
                  Text(tx['albumLocked']),
              ],
            ),
          ),
        );
      }
    }
    return LessonScaffold(
      subject: 'physics',
      title: tx['albumTitle'],
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'knowledge_album',
        kind: FeedbackTargetKind.game,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: cards.isEmpty ? [Text(tx['albumEmpty'])] : cards,
      ),
    );
  }
}
