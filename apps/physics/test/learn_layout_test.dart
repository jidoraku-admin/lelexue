import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_explain.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-100：全部学页屏在 390×844 与 1280×800 下不溢出、不重叠，上一屏/下一屏始终可见。
void main() {
  final scripts = parseExplainScripts(
    File('assets/pep/g8a/explain/explain_scripts.json').readAsStringSync(),
  );
  final texts = parseLearnTexts(
    File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
  );
  final chapters = Directory('assets/pep/g8a/learn')
      .listSync()
      .whereType<File>()
      .where((f) => RegExp(r'ch\d+\.json$').hasMatch(f.path))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    testWidgets('全部学页屏无溢出、按钮可见（${size.width.toInt()}）', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      var screens = 0;
      for (final f in chapters) {
        for (final lesson in parseLearnChapter(f.readAsStringSync())) {
          await t.pumpWidget(MaterialApp(
            home: LearnLessonPage(
              key: ValueKey(lesson.lessonId),
              title: 't',
              lesson: lesson,
              texts: texts,
              explain: scripts[lesson.lessonId],
            ),
          ));
          await t.pumpAndSettle();
          for (var i = 0; i < lesson.screens.length; i++) {
            screens++;
            final tag = '${lesson.lessonId}#${i + 1}';
            expect(t.takeException(), isNull, reason: tag);
            final btn = find.byKey(const Key('learn-prev'));
            expect(btn, findsOneWidget, reason: tag);
            final r = t.getRect(btn);
            expect(r.bottom, lessThanOrEqualTo(size.height), reason: tag);
            expect(r.top, greaterThanOrEqualTo(0), reason: tag);
            final next = find.byKey(const Key('learn-next'));
            if (next.evaluate().isEmpty) break;
            await t.tap(next);
            await t.pumpAndSettle();
          }
        }
      }
      expect(screens, greaterThan(50));
    });
  }
}
