// 知识卡册（PH-IN-15）：每节学完得一张要点卡；集齐本章卡开放章 Boss。
import 'package:material_ui/material_ui.dart';

import '../core/lessons.dart';
import 'learn_data.dart';

/// 某章是否集齐：该章有学习数据的节全部学完（无学习数据的章不设此条件）。
bool chapterCardsComplete(
  PhysicsCatalog catalog,
  int chapter,
  Map<String, LearnLesson> data,
  bool Function(String lessonKey) learned,
) {
  for (var l = 1; l <= catalog.lessonCount(chapter); l++) {
    final k = lessonKey(chapter, l);
    if (data.containsKey(k) && !learned(k)) return false;
  }
  return true;
}

class KnowledgeAlbumPage extends StatelessWidget {
  const KnowledgeAlbumPage({
    super.key,
    required this.catalog,
    required this.data,
    required this.learned,
  });

  final PhysicsCatalog catalog;
  final Map<String, LearnLesson> data;
  final bool Function(String lessonKey) learned;

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[];
    for (var ch = 1; ch <= catalog.unitCount; ch++) {
      for (var l = 1; l <= catalog.lessonCount(ch); l++) {
        final k = lessonKey(ch, l);
        final lesson = data[k];
        if (lesson == null) continue;
        cards.add(
          Card(
            key: Key('album-card-$k'),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    catalog.lessonTitle(ch, l),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  if (learned(k))
                    for (final p in lesson.keyPoints) Text('• $p')
                  else
                    const Text('学完这一节，得到要点卡。'),
                ],
              ),
            ),
          ),
        );
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('知识卡册')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: cards.isEmpty ? const [Text('学习内容准备中。')] : cards,
      ),
    );
  }
}
