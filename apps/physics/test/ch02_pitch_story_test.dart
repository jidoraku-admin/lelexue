import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch02_pitch_observation.dart';
import 'package:lelexue_physics/ch02_pitch_observation_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('音调观测页可看回声故事第 2 段，并可跳过', (tester) async {
    final data = parsePitchScenarios(
      File('assets/pep/g8a/data/ch02-pitch-observation.json').readAsStringSync(),
    );
    await tester.pumpWidget(
      MaterialApp(home: Ch02PitchObservationPage(scenarios: data)),
    );
    await tester.tap(find.byKey(const Key('echo-story-open')));
    await tester.pump();
    expect(find.textContaining('高低不齐'), findsOneWidget);
    await tester.tap(find.text('跳过'));
    await tester.pumpAndSettle();
    expect(find.textContaining('高低不齐'), findsNothing);
  });

  testWidgets('音调观测页停留约 20 分钟弹出休息提示，可关闭（0043）', (tester) async {
    final data = parsePitchScenarios(
      File('assets/pep/g8a/data/ch02-pitch-observation.json').readAsStringSync(),
    );
    await tester.pumpWidget(
      MaterialApp(home: Ch02PitchObservationPage(scenarios: data)),
    );
    expect(find.byKey(const Key('rest-reminder')), findsNothing);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(minutes: 1));
    }
    expect(find.byKey(const Key('rest-reminder')), findsOneWidget);
    await tester.tap(find.byKey(const Key('rest-reminder-dismiss')));
    await tester.pump();
    expect(find.byKey(const Key('rest-reminder')), findsNothing);
  });
}
