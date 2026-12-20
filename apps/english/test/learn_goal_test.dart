import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/learn_script.dart';
import 'package:lelexue_english/ui/learn_flow_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-294：学习关第一屏显示本课学习目标；缺数据不报错。
void main() {
  setUp(() => SpeechPlayer.enabled = false);

  final scripts = parseLearnScripts(
    File('assets/learn/pep/unit1.json').readAsStringSync(),
  );

  test('Unit 1 每课都有「学完你能」开头的目标句', () {
    for (final s in scripts.values) {
      expect(s.goal, isNotNull);
      expect(s.goal, startsWith('学完你能'));
    }
  });

  testWidgets('第一屏显示目标，下一屏不再显示', (t) async {
    await t.pumpWidget(MaterialApp(home: LearnFlowPage(script: scripts[1]!)));
    expect(find.byKey(const Key('learn-goal')), findsOneWidget);
    expect(find.text(scripts[1]!.goal!), findsOneWidget);
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pump();
    expect(find.byKey(const Key('learn-goal')), findsNothing);
  });

  testWidgets('课数据没有目标时不显示也不报错', (t) async {
    final parsed = parseLearnScripts(
      '{"lessons":[{"lessonId":"u9-a","screens":'
      '[{"type":"scene","text":"hi"}],"keyPoints":["k"]}]}',
    );
    expect(parsed[1]!.goal, isNull);
    await t.pumpWidget(MaterialApp(home: LearnFlowPage(script: parsed[1]!)));
    expect(find.byKey(const Key('learn-goal')), findsNothing);
    expect(find.byKey(const Key('learn-screen-0')), findsOneWidget);
  });
}
