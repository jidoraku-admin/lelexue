// MA-130：「学」页每屏有配图或可拖演示、有朗读喇叭；纯文字屏数为 0。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:lelexue_math/learn/lesson_stage.dart';
import 'package:lelexue_math/learn/learn_visual.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final lessons = parseLearnUnit(
    File('assets/pep/g3a/learn/unit01.json').readAsStringSync(),
  );

  test('第一单元每屏 visual 非空且是已知编号，纯文字屏数为 0', () {
    expect(lessons, isNotEmpty);
    var textOnly = 0;
    for (final l in lessons.values) {
      for (final s in l.screens) {
        if (!learnVisualKnown(s.visual)) textOnly++;
      }
    }
    expect(textOnly, 0);
  });

  test('演示屏用可拖演示，描述是操作提示', () {
    final raw = jsonDecode(
      File('assets/pep/g3a/learn/unit01.json').readAsStringSync(),
    );
    for (final l in raw['lessons'] as List) {
      for (final s in l['screens'] as List) {
        if (s['type'] == 'demo') {
          expect(learnDraggableIds, contains(s['visual']));
          expect(s['text'] as String, startsWith('拖动'));
        }
      }
    }
  });

  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    testWidgets('${size.width.toInt()}×${size.height.toInt()} 逐屏点到底，每屏有图和喇叭', (
      t,
    ) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final lesson = lessons.values.first;
      await t.pumpWidget(
        MaterialApp(
          home: LearnPage(title: '测试', lesson: lesson, onLearned: () {}),
        ),
      );
      for (final s in lesson.screens) {
        await t.pump();
        expect(find.byKey(const Key('learn-speaker')), findsOneWidget);
        // 第一屏（情景屏）有课图时，图位是该课的舞台图（MathLessonStageArt），其余屏是 LearnVisual。
        final stage = find.byType(MathLessonStageArt);
        if (stage.evaluate().isNotEmpty) {
          expect(s.type, 'scene');
          expect(find.byType(LearnVisual), findsNothing);
        } else {
          expect(find.byType(LearnVisual), findsOneWidget);
        }
        if (s.type == 'demo') {
          await t.drag(
            find.byKey(const Key('viewpoint-slider')),
            const Offset(400, 0),
          );
          await t.pump();
          expect(find.textContaining('站在上面看'), findsOneWidget);
        }
        final next = find.byKey(const Key('learn-next'));
        if (s.type == 'check' || s.type == 'keypoints') break;
        await t.tap(next);
      }
    });
  }

  testWidgets('点喇叭：无朗读能力的设备给出提示，不假装在读', (t) async {
    final lesson = lessons.values.first;
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(title: '测试', lesson: lesson, onLearned: () {}),
      ),
    );
    await t.tap(find.byKey(const Key('learn-speaker')));
    await t.pump();
    expect(find.byKey(const Key('learn-speaker-hint')), findsOneWidget);
  });

  testWidgets('展开演示：拖到底显示 6 个面', (t) async {
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: UnfoldDemo())));
    expect(find.text('拖动滑块，把盒子摊开。'), findsOneWidget);
    await t.drag(find.byKey(const Key('unfold-slider')), const Offset(800, 0));
    await t.pump();
    expect(find.textContaining('一共 6 个面'), findsOneWidget);
  });

  // 待补清单（docs/ma-130-learn-visual-todo.md）：其余单元尚无 visual，如实锁定，不假装已有。
  test('待补单元：第 2～7 单元尚未配 visual，补完一个单元就从这里移除', () {
    for (final u in const [2, 3, 4, 5, 6, 7]) {
      final ls = parseLearnUnit(
        File('assets/pep/g3a/learn/unit0$u.json').readAsStringSync(),
      );
      final textOnly = [
        for (final l in ls.values)
          for (final s in l.screens)
            if (!learnVisualKnown(s.visual)) s,
      ];
      expect(textOnly, isNotEmpty, reason: '第 $u 单元若已补齐，请从待补清单移除');
    }
  });
}
