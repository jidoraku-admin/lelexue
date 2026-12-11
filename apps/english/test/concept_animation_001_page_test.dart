import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/concept_animation_001.dart';
import 'package:lelexue_english/ui/concept_animation_001_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('6 镜都有对应素材文件', () {
    for (final c in concept001Segment.cues) {
      expect(
        File(ConceptAnimation001Page.artPath(c.shot)).existsSync(),
        isTrue,
        reason: c.shot,
      );
    }
  });

  testWidgets('问候时段页：显示字幕，可跳过', (tester) async {
    SpeechPlayer.enabled = false;
    await tester.pumpWidget(const MaterialApp(home: ConceptAnimation001Page()));
    await tester.pump();
    expect(find.text('一天有四个时段。'), findsOneWidget);
    await tester.tap(find.byKey(const Key('story-skip-all')));
    await tester.pump();
    expect(find.text('故事看完啦！'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
