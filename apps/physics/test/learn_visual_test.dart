import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-102：第一单元每屏有配图/可拖演示（visual 或 sim），每屏有朗读喇叭；纯文字屏数为 0。
void main() {
  final texts = parseLearnTexts(
    File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
  );
  final ch01 = parseLearnChapter(
    File('assets/pep/g8a/learn/ch01.json').readAsStringSync(),
  );

  test('第一单元纯文字屏数为 0', () {
    var n = 0;
    for (final l in ch01) {
      for (var i = 0; i < l.screens.length; i++) {
        n++;
        expect(
          l.screens[i].hasVisual,
          isTrue,
          reason: '${l.lessonId}#${i + 1}',
        );
      }
    }
    expect(n, 25); // PH-IN-195：第 1、3 课各拆出 2 屏
  });

  for (final ch in ['ch02', 'ch03', 'ch04', 'ch05', 'ch06']) {
    test('$ch 纯文字屏数为 0', () {
      final ch02 = parseLearnChapter(
        File('assets/pep/g8a/learn/$ch.json').readAsStringSync(),
      );
      for (final l in ch02) {
        for (var i = 0; i < l.screens.length; i++) {
          expect(
            l.screens[i].hasVisual,
            isTrue,
            reason: '${l.lessonId}#${i + 1}',
          );
        }
      }
    });
  }

  testWidgets('每屏有喇叭；演示屏能拖/点到底', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    var demos = 0;
    for (final lesson in ch01) {
      await t.pumpWidget(
        MaterialApp(
          home: LearnLessonPage(
            key: ValueKey(lesson.lessonId),
            title: 't',
            lesson: lesson,
            texts: texts,
            simBuilder: (_) => const SizedBox(),
          ),
        ),
      );
      await t.pumpAndSettle();
      for (var i = 0; i < lesson.screens.length; i++) {
        final tag = '${lesson.lessonId}#${i + 1}';
        expect(
          find.byKey(const Key('learn-speaker')),
          findsOneWidget,
          reason: tag,
        );
        if (lesson.screens[i].visual != null) {
          demos++;
          expect(
            find.byKey(ValueKey('learn-visual-$i')),
            findsOneWidget,
            reason: tag,
          );
        }
        await t.ensureVisible(find.byKey(const Key('learn-speaker')));
        await t.tap(find.byKey(const Key('learn-speaker')));
        await t.pump();
        // 测试机无朗读能力：提示出现，不假装在读。
        expect(
          find.byKey(const Key('learn-speaker-hint')),
          findsOneWidget,
          reason: tag,
        );
        final c = lesson.screens[i].check;
        if (c != null) {
          await t.tap(find.byKey(Key('learn-option-${c.answer}')));
          await t.pump();
        }
        final next = find.byKey(const Key('learn-next'));
        if (next.evaluate().isEmpty) break;
        await t.tap(next);
        await t.pumpAndSettle();
      }
    }
    // 配图整改（PH-IN-218）会把部分抽象演示换成代码画的图，演示屏数只设下限，不再写死。
    expect(demos, greaterThanOrEqualTo(10));
  });
}
