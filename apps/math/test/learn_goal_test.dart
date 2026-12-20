// MA-51：学习关第一屏显示本课目标；缺数据不报错、不显示。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:material_ui/material_ui.dart';

const _withGoal = '''
{"lessons":[{"lessonId":"a","goal":"学完你能数一数。","screens":[
 {"type":"scene","text":"第一屏"},{"type":"keypoints","text":"要点","keyPoints":["甲"]}]}]}''';
const _noGoal = '''
{"lessons":[{"lessonId":"a","screens":[
 {"type":"scene","text":"第一屏"},{"type":"keypoints","text":"要点","keyPoints":["甲"]}]}]}''';

Widget _page(String raw) => MaterialApp(
  home: LearnPage(
    title: 't',
    lesson: parseLearnUnit(raw)['a']!,
    onLearned: () {},
  ),
);

void main() {
  testWidgets('第一屏显示目标，第二屏不显示', (tester) async {
    await tester.pumpWidget(_page(_withGoal));
    expect(find.byKey(const Key('learn-goal')), findsOneWidget);
    expect(find.textContaining('学完你能数一数'), findsOneWidget);
    await tester.tap(find.byKey(const Key('learn-next')));
    await tester.pump();
    expect(find.byKey(const Key('learn-goal')), findsNothing);
  });

  testWidgets('缺目标数据不报错、不显示', (tester) async {
    await tester.pumpWidget(_page(_noGoal));
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('learn-goal')), findsNothing);
  });

  test('第 1 单元每课都有「学完你能」目标', () {
    final m = parseLearnUnit(
      File('assets/pep/g3a/learn/unit01.json').readAsStringSync(),
    );
    expect(m.length, 3);
    for (final l in m.values) {
      expect(l.goal, startsWith('学完你能'), reason: l.lessonId);
    }
  });
}
