import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-29：学习关第一屏显示本课学习目标；缺数据不报错。
const _raw = '''
{"source":"测试","authored_by":"human","lessons":[
{"lessonId":"a","goal":"学完你能：测试目标。","screens":[
 {"type":"phenomenon","text":"现象一"},{"type":"phenomenon","text":"现象二"}]},
{"lessonId":"b","screens":[{"type":"phenomenon","text":"无目标"}]}]}
''';

LearnTexts _texts() =>
    parseLearnTexts(File('assets/pep/g8a/learn/ui.json').readAsStringSync());

Widget _app(LearnLesson l) => MaterialApp(
  home: LearnLessonPage(title: 't', lesson: l, texts: _texts()),
);

void main() {
  final ls = parseLearnChapter(_raw);
  testWidgets('第一屏显示学习目标，翻页后不显示', (t) async {
    await t.pumpWidget(_app(ls[0]));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('learn-goal')), findsOneWidget);
    expect(find.text('学完你能：测试目标。'), findsOneWidget);
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('learn-goal')), findsNothing);
  });
  testWidgets('缺目标数据不报错、不显示', (t) async {
    await t.pumpWidget(_app(ls[1]));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('learn-goal')), findsNothing);
    expect(find.text('无目标'), findsOneWidget);
  });
  test('第一章每课都有目标且以「学完你能」开头', () {
    final raw = File('assets/pep/g8a/learn/ch01.json').readAsStringSync();
    for (final l in parseLearnChapter(raw)) {
      expect(l.goal, startsWith('学完你能'));
    }
  });
}
