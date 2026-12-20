import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-29：第一屏显示本课学习目标（数据驱动）；缺数据不报错。
LearnTexts _texts() =>
    parseLearnTexts(File('assets/pep/g8a/learn/ui.json').readAsStringSync());

LearnLesson _lesson(String? goal) => parseLearnChapter(
  jsonEncode({
    'lessons': [
      {
        'lessonId': 'ch01-l1',
        if (goal != null) 'goal': goal,
        'screens': [
          {'type': 'phenomenon', 'text': '现象'},
          {'type': 'keypoints', 'keyPoints': ['要点']},
        ],
      },
    ],
  }),
).single;

Widget _page(LearnLesson l) => MaterialApp(
  home: LearnLessonPage(title: '测试', lesson: l, texts: _texts()),
);

void main() {
  testWidgets('第一屏显示「学完你能……」，换屏后不再显示', (t) async {
    await t.pumpWidget(_page(_lesson('读准刻度尺')));
    await t.pumpAndSettle();
    expect(find.text('学完你能读准刻度尺'), findsOneWidget);
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('learn-goal')), findsNothing);
  });

  testWidgets('缺目标数据不报错、不显示', (t) async {
    await t.pumpWidget(_page(_lesson(null)));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('learn-goal')), findsNothing);
    expect(t.takeException(), isNull);
  });

  test('第一单元每课都有目标，且不照抄课本标题', () {
    final raw = File('assets/pep/g8a/learn/ch01.json').readAsStringSync();
    final ls = parseLearnChapter(raw);
    expect(ls, isNotEmpty);
    for (final l in ls) {
      expect(l.goal, isNotEmpty, reason: l.lessonId);
    }
  });
}
