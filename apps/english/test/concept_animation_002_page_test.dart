import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/concept_animation_002.dart';
import 'package:lelexue_english/ui/concept_animation_002_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('告别 6 镜都有场景图', () {
    for (final c in concept002Segment.cues) {
      expect(
        File(ConceptAnimation002Page.artPath(c.shot)).existsSync(),
        isTrue,
        reason: c.shot,
      );
    }
  });

  testWidgets('告别页：显示字幕，可跳过', (tester) async {
    SpeechPlayer.enabled = false;
    await tester.pumpWidget(
      const MaterialApp(home: ConceptAnimation002Page(playerName: 'Amy')),
    );
    await tester.pump();
    expect(find.text('要分开的时候，怎么说？'), findsOneWidget);
    await tester.tap(find.byKey(const Key('story-skip-all')));
    await tester.pump();
    expect(find.text('故事看完啦！'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
