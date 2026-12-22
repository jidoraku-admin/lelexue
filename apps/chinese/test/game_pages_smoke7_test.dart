// CH-90 第七批：学习页（含生字卡）与知识卡册在 390、1280 宽下走完并显示本课要点/卡片。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/ui/learn_page.dart';
import 'package:material_ui/material_ui.dart';

import 'volume_paths.dart';

UnitLearn _learn() => UnitLearn.fromJson(
  jsonDecode(File('$testVolumeDir/chinese-learn-unit1.json').readAsStringSync())
      as Map<String, dynamic>,
);

const _sizes = <String, Size>{'390': Size(390, 844), '1280': Size(1280, 800)};

void _setSize(WidgetTester tester, Size s) {
  tester.view.physicalSize = s;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  for (final e in _sizes.entries) {
    testWidgets('学习页 @${e.key} 逐课走到本课要点并完成', (tester) async {
      _setSize(tester, e.value);
      for (final l in _learn().lessons) {
        var completed = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: LearnPage(
              key: ValueKey('lp-${l.lesson}'),
              lesson: l,
              onComplete: () => completed++,
            ),
          ),
        );
        for (var i = 0; i < l.screens.length; i++) {
          expect(
            find.byKey(ValueKey('learn-screen-$i')),
            findsOneWidget,
            reason: '第 ${l.lesson} 课第 $i 屏空白',
          );
          final s = l.screens[i];
          if (s.isCheck) {
            await tester.tap(
              find.byKey(ValueKey('learn-option-${s.answerIndex}')),
            );
            await tester.pump();
          }
          final next = find.byKey(const ValueKey('learn-next'));
          await tester.ensureVisible(next);
          await tester.tap(next);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '第 ${l.lesson} 课');
        }
        expect(find.byKey(const ValueKey('learn-summary')), findsOneWidget);
        final fin = find.byKey(const ValueKey('learn-finish'));
        await tester.ensureVisible(fin);
        await tester.tap(fin);
        await tester.pumpAndSettle();
        expect(completed, 1, reason: '第 ${l.lesson} 课未回调完成');
      }
    });

    testWidgets('知识卡册 @${e.key} 显示已学课的卡', (tester) async {
      _setSize(tester, e.value);
      final lessons = _learn().lessons;
      await tester.pumpWidget(
        MaterialApp(
          home: KnowledgeCardBookPage(lessons: lessons, learned: (_) => true),
        ),
      );
      expect(tester.takeException(), isNull);
      for (final l in lessons) {
        expect(find.byKey(ValueKey('card-${l.lesson}')), findsOneWidget);
      }
    });
  }
}
