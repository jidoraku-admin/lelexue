// PH-IN-120 ⑥：学页分步演示不再自带「上一步/下一步」，只留学页的「上一屏/下一屏」。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_demo.dart';

void main() {
  testWidgets('分步演示屏无「上一步/下一步」，步骤全列出', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final texts = parseLearnTexts(
      File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
    );
    var checked = 0;
    for (final ch in ['ch01', 'ch02', 'ch03']) {
      for (final lesson in parseLearnChapter(
        File('assets/pep/g8a/learn/$ch.json').readAsStringSync(),
      )) {
        final idx = lesson.screens.indexWhere(
          (s) => s.visual?.template == ExplainTemplates.stepThrough,
        );
        if (idx < 0) continue;
        await t.pumpWidget(
          MaterialApp(
            home: LearnLessonPage(
              key: ValueKey(lesson.lessonId),
              title: 't',
              lesson: lesson,
              texts: texts,
              initialScreen: idx,
              simBuilder: (_) => const SizedBox(),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(find.text('上一步'), findsNothing, reason: lesson.lessonId);
        expect(find.text('下一步'), findsNothing, reason: lesson.lessonId);
        expect(find.byKey(const Key('learn-step-0')), findsOneWidget);
        checked++;
      }
    }
    expect(checked, greaterThan(0));
  });
}
