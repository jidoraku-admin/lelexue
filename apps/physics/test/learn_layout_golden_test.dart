import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_explain.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-100：学页第 1 屏 golden（390×844 与 1280×800）。
void main() {
  final scripts = parseExplainScripts(
    File('assets/pep/g8a/explain/explain_scripts.json').readAsStringSync(),
  );
  final texts = parseLearnTexts(
    File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
  );
  final lesson = parseLearnChapter(
    File('assets/pep/g8a/learn/ch01.json').readAsStringSync(),
  ).first;
  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    testWidgets('学页第 1 屏 golden ${size.width.toInt()}', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(RepaintBoundary(
        child: MaterialApp(
          home: LearnLessonPage(
            title: 't',
            lesson: lesson,
            texts: texts,
            explain: scripts[lesson.lessonId],
          ),
        ),
      ));
      await t.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/ph_in_100_learn_${size.width.toInt()}.png'),
      );
    });
  }
}
