import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/concept_animation_006.dart';
import 'package:lelexue_english/ui/concept_animation_006_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('互相介绍 7 镜都有场景图', () {
    for (final c in concept006Segment.cues) {
      expect(
        File(ConceptAnimation006Page.artPath(c.shot)).existsSync(),
        isTrue,
        reason: c.shot,
      );
    }
  });

  test('配音路径与 manifest 一致，c6-1、c6-7 无配音', () {
    final lines =
        (jsonDecode(
              File(
                '../../docs/data/english-u1-concept-anim-006-voice.json',
              ).readAsStringSync(),
            )
            as Map)['lines']
        as List;
    final voiced = <String>{};
    for (final l in lines) {
      final shot = l['shot'] as String;
      voiced.add(shot);
      expect(
        ConceptAnimation006Page.voicePath(shot),
        'voice/concept/006/${l['file']}',
      );
    }
    for (final c in concept006Segment.cues) {
      if (!voiced.contains(c.shot)) {
        expect(ConceptAnimation006Page.voicePath(c.shot), isNull);
      }
    }
  });

  testWidgets('互相介绍页：显示字幕，可跳过', (tester) async {
    SpeechPlayer.enabled = false;
    await tester.pumpWidget(
      const MaterialApp(home: ConceptAnimation006Page(playerName: 'Amy')),
    );
    await tester.pump();
    expect(find.text('第一次见面，怎么互相介绍？'), findsOneWidget);
    await tester.tap(find.byKey(const Key('story-skip-all')));
    await tester.pump();
    expect(find.text('故事看完啦！'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
