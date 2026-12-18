import 'support/lamp_texts_fixture.dart';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/choice_level_page.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'support/echo_story_fixture.dart';
import 'package:lelexue_physics/story/rest_reminder_banner.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const cases = [
    ('assets/pep/g8a/data/ch02-sound-concept.json', 0, '山谷无声'),
    ('assets/pep/g8a/data/ch02-sound-application.json', 2, '回声迷路'),
  ];
  for (final c in cases) {
    final path = c.$1;
    testWidgets('$path 可看回声故事并跳过', (tester) async {
      final level =
          ChoiceLevelLoader().parseLevel(File(c.$1).readAsStringSync());
      await tester.pumpWidget(MaterialApp(
        home: ChoiceLevelPage(lampTexts: testLampTexts, level: level, story: echoStory[c.$2]),
      ));
      await tester.tap(find.byKey(const Key('echo-story-open')));
      await tester.pump();
      expect(find.textContaining(c.$3), findsOneWidget);
      await tester.tap(find.text('跳过'));
      await tester.pumpAndSettle();
      expect(find.textContaining(c.$3), findsNothing);
    });
  }

  testWidgets('未传故事段时不显示入口', (tester) async {
    final level = ChoiceLevelLoader().parseLevel(
      File('assets/pep/g8a/data/ch02-sound-concept.json').readAsStringSync(),
    );
    await tester.pumpWidget(MaterialApp(home: ChoiceLevelPage(lampTexts: testLampTexts, level: level)));
    expect(find.byKey(const Key('echo-story-open')), findsNothing);
  });

  testWidgets('挂接故事的关卡约 20 分钟后出现休息提示', (tester) async {
    final level = ChoiceLevelLoader().parseLevel(
      File('assets/pep/g8a/data/ch02-sound-concept.json').readAsStringSync(),
    );
    await tester.pumpWidget(MaterialApp(
      home: ChoiceLevelPage(lampTexts: testLampTexts, level: level, story: echoStory[0]),
    ));
    expect(find.byType(RestReminderBanner), findsOneWidget);
    await tester.pump(const Duration(minutes: 21));
    expect(find.textContaining('休息'), findsWidgets);
  });
}
