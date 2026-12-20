// PH-IN-29：学习关第一屏显示本课学习目标；目录缺 goal 时不显示、不报错。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/catalog.dart';
import 'package:lelexue_physics/core/lessons.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';

const _raw = '''
{"source":"测试","authored_by":"human","lessons":[{"lessonId":"ch01-l1","screens":[
 {"type":"phenomenon","text":"现象"},
 {"type":"keypoints","keyPoints":["要点甲","要点乙","要点丙"]}]}]}
''';

Widget _page(String? goal) => MaterialApp(
  home: LearnLessonPage(
    title: '测试课',
    lesson: parseLearnChapter(_raw).first,
    goal: goal,
    texts: parseLearnTexts(
      File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
    ),
  ),
);

void main() {
  testWidgets('第一屏显示学习目标，翻到下一屏后不再显示', (t) async {
    await t.pumpWidget(_page('学完你能说出速度的意思。'));
    expect(find.byKey(const Key('learn-goal')), findsOneWidget);
    expect(find.textContaining('学完你能'), findsOneWidget);
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('learn-goal')), findsNothing);
  });

  testWidgets('没有目标（null 或空）时不显示也不报错', (t) async {
    await t.pumpWidget(_page(null));
    expect(find.byKey(const Key('learn-goal')), findsNothing);
    await t.pumpWidget(_page(''));
    expect(find.byKey(const Key('learn-goal')), findsNothing);
  });

  test('目录里第一单元每课都有目标，其余单元缺省为空', () {
    final c = PhysicsCatalog.parse(
      File('assets/pep/g8a/data/catalog.json').readAsStringSync(),
    );
    PhysicsCatalog.current = c;
    addTearDown(PhysicsCatalog.resetForTest);
    for (var i = 1; i <= c.unit(1).lessons.length; i++) {
      final g = lessonGoal(1, i);
      expect(g, startsWith('学完你能'));
      expect(g!.length, lessThan(40));
    }
    expect(lessonGoal(2, 1), isNull);
    expect(lessonGoal(1, 99), isNull);
  });
}
