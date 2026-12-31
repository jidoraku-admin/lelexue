import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-157：第 2 节「运动的描述」学首屏在小屏与宽屏都显示配图，且不溢出。
void main() {
  final texts = parseLearnTexts(
    File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
  );
  final lesson = parseLearnChapter(
    File('assets/pep/g8a/learn/ch01.json').readAsStringSync(),
  ).firstWhere((l) => l.lessonId == 'ch01-l2');

  for (final size in const [Size(360, 640), Size(1280, 800)]) {
    final name = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets('ch01-l2 首屏在 $name 有配图', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: LearnLessonPage(
            title: 't',
            lesson: lesson,
            texts: texts,
            simBuilder: (_) => const SizedBox(height: 10),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('learn-figure-0')), findsOneWidget);
      expect(find.byKey(const Key('frame-fig-canvas')), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
