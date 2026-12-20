import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/ui/learn_page.dart';
import 'package:material_ui/material_ui.dart';

import 'volume_paths.dart';

/// CH-76：学习关第一屏显示本课学习目标；缺数据不报错、不显示。
LessonLearn _lesson({String? goal}) => LessonLearn.fromJson({
  'lesson': 1,
  'title': '一',
  'screens': [
    {'type': 'intro', 'text': '开场'},
    {'type': 'intro', 'text': '第二屏'},
  ],
  'keyPoints': ['甲'],
  if (goal != null) 'goal': goal,
});

Widget _page(LessonLearn l, {int start = 0}) => MaterialApp(
  home: LearnPage(
    key: UniqueKey(),
    lesson: l,
    onComplete: () {},
    startScreen: start,
  ),
);

void main() {
  testWidgets('第一屏显示学习目标', (t) async {
    await t.pumpWidget(_page(_lesson(goal: '学完你能认出生字。')));
    expect(find.byKey(const ValueKey('learn-goal')), findsOneWidget);
    expect(find.text('学完你能认出生字。'), findsOneWidget);
  });

  testWidgets('缺目标不报错、不显示', (t) async {
    await t.pumpWidget(_page(_lesson()));
    expect(find.byKey(const ValueKey('learn-goal')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('空白目标视为缺省；非第一屏不显示', (t) async {
    await t.pumpWidget(_page(_lesson(goal: '  ')));
    expect(find.byKey(const ValueKey('learn-goal')), findsNothing);
    await t.pumpWidget(_page(_lesson(goal: '学完你能读。'), start: 1));
    expect(find.byKey(const ValueKey('learn-goal')), findsNothing);
  });

  test('第一单元每课都有「学完你能」开头的目标', () {
    final u = UnitLearn.fromJson(
      jsonDecode(
        File('$testVolumeDir/chinese-learn-unit1.json').readAsStringSync(),
      ) as Map<String, dynamic>,
    );
    for (final l in u.lessons) {
      expect(l.goal, isNotNull, reason: '第 ${l.lesson} 课缺目标');
      expect(l.goal!.startsWith('学完你能'), isTrue);
    }
  });
}
