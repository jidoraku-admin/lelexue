import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/opening_animation.dart';
import 'package:lelexue_english/ui/opening_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('开场 5 镜都有镜头图，且通过验收', () {
    for (final c in openingSegment.cues) {
      expect(
        File(OpeningPage.artPath(c.shot)).existsSync(),
        isTrue,
        reason: c.shot,
      );
    }
    expect(validateOpening(const OpeningSpec()), isEmpty);
  });

  testWidgets('开场页：显示字幕与玩家名，可跳过', (tester) async {
    SpeechPlayer.enabled = false;
    await tester.pumpWidget(
      const MaterialApp(home: OpeningPage(playerName: 'Amy')),
    );
    await tester.pump();
    expect(find.text("Hi, I'm Xiaole!"), findsOneWidget);
    await tester.tap(find.byKey(const Key('story-subtitle')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('story-skip-all')));
    await tester.pump();
    expect(find.text('故事看完啦！'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
