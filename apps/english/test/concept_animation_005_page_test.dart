import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/concept_animation_005.dart';
import 'package:lelexue_english/ui/concept_animation_005_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('自我介绍 7 镜都有场景图', () {
    for (final c in concept005Segment.cues) {
      expect(
        File(ConceptAnimation005Page.artPath(c.shot)).existsSync(),
        isTrue,
        reason: c.shot,
      );
    }
  });

  test('配音路径与 manifest 一致，c5-1、c5-6 无配音', () {
    final lines =
        (jsonDecode(
              File(
                '../../docs/data/english-u1-concept-anim-005-voice.json',
              ).readAsStringSync(),
            )
            as Map)['lines']
        as List;
    final voiced = <String>{};
    for (final l in lines) {
      final shot = l['shot'] as String;
      voiced.add(shot);
      expect(
        ConceptAnimation005Page.voicePath(shot),
        'voice/concept/005/${l['file']}',
      );
    }
    for (final c in concept005Segment.cues) {
      if (!voiced.contains(c.shot)) {
        expect(ConceptAnimation005Page.voicePath(c.shot), isNull);
      }
    }
  });

  testWidgets('自我介绍页：显示字幕，可跳过', (tester) async {
    SpeechPlayer.enabled = false;
    await tester.pumpWidget(
      const MaterialApp(home: ConceptAnimation005Page(playerName: 'Amy')),
    );
    await tester.pump();
    expect(find.text('想告诉别人自己是谁，怎么说？'), findsOneWidget);
    await tester.tap(find.byKey(const Key('story-skip-all')));
    await tester.pump();
    expect(find.text('故事看完啦！'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
