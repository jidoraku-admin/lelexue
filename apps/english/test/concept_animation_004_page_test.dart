import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/concept_animation_004.dart';
import 'package:lelexue_english/ui/concept_animation_004_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('询问名字 7 镜都有场景图', () {
    for (final c in concept004Segment.cues) {
      expect(
        File(ConceptAnimation004Page.artPath(c.shot)).existsSync(),
        isTrue,
        reason: c.shot,
      );
    }
  });

  test('配音路径与 manifest 一致，c4-1、c4-6 无配音', () {
    final lines =
        (jsonDecode(
              File(
                '../../docs/data/english-u1-concept-anim-004-voice.json',
              ).readAsStringSync(),
            )
            as Map)['lines']
        as List;
    final voiced = <String>{};
    for (final l in lines) {
      final shot = l['shot'] as String;
      voiced.add(shot);
      expect(
        ConceptAnimation004Page.voicePath(shot),
        'voice/concept/004/${l['file']}',
      );
    }
    for (final c in concept004Segment.cues) {
      if (!voiced.contains(c.shot)) {
        expect(ConceptAnimation004Page.voicePath(c.shot), isNull);
      }
    }
  });

  testWidgets('询问名字页：显示字幕，可跳过', (tester) async {
    SpeechPlayer.enabled = false;
    await tester.pumpWidget(
      const MaterialApp(home: ConceptAnimation004Page(playerName: 'Amy')),
    );
    await tester.pump();
    expect(find.text('想知道对方叫什么，怎么问？'), findsOneWidget);
    await tester.tap(find.byKey(const Key('story-skip-all')));
    await tester.pump();
    expect(find.text('故事看完啦！'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
