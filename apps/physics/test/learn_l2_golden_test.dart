import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_explain.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-157：第 2 节「运动的描述」学首屏 golden（360×640 与 1280×800）抽查。
void main() {
  final scripts = parseExplainScripts(
    File('assets/pep/g8a/explain/explain_scripts.json').readAsStringSync(),
  );
  final texts = parseLearnTexts(
    File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
  );
  final lesson = parseLearnChapter(
    File('assets/pep/g8a/learn/ch01.json').readAsStringSync(),
  ).firstWhere((l) => l.lessonId == 'ch01-l2');
  for (final size in const [Size(360, 640), Size(1280, 800)]) {
    testWidgets('第 2 节学首屏 golden ${size.width.toInt()}', (t) async {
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
        matchesGoldenFile('goldens/ph_in_157_l2_${size.width.toInt()}.png'),
      );
    });
  }

  testWidgets('360×640：首屏先是情景图（整张在可视区内），示意图在其下方', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      home: LearnLessonPage(
        title: 't',
        lesson: lesson,
        texts: texts,
        explain: scripts[lesson.lessonId],
      ),
    ));
    await t.pumpAndSettle();
    final scene = t.getRect(find.byKey(const ValueKey('learn-scene-0')));
    expect(scene.top, greaterThan(0));
    expect(scene.bottom, lessThanOrEqualTo(640));
    final fig = t.getRect(find.byKey(const ValueKey('learn-figure-0')));
    expect(fig.top, greaterThanOrEqualTo(scene.bottom), reason: '示意图在情景图下方，不叠');
    expect(fig.height, greaterThan(100));
  });
}
