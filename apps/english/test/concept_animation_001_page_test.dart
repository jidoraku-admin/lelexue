import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/concept_animation_001.dart';
import 'package:lelexue_english/ui/concept_animation_001_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('问候时段 5 镜都有镜头图，且通过验收', () {
    for (final c in concept001Segment.cues) {
      expect(
        File(ConceptAnimation001Page.artPath(c.shot)).existsSync(),
        isTrue,
        reason: c.shot,
      );
    }
    expect(validateConcept001(concept001Segment), isEmpty);
  });

  test('配音路径与 manifest 的文件名一致，首镜无配音', () {
    final lines =
        (jsonDecode(
              File('../../docs/data/english-u1-concept-anim-001-voice.json')
                  .readAsStringSync(),
            ) as Map)['lines']
            as List;
    for (final l in lines) {
      expect(
        ConceptAnimation001Page.voicePath(l['shot'] as String),
        'voice/concept/001/${l['file']}',
      );
    }
    expect(ConceptAnimation001Page.voicePath('c1-1'), isNull);
  });

  testWidgets('问候时段页：显示字幕，可跳过', (tester) async {
    SpeechPlayer.enabled = false;
    await tester.pumpWidget(const MaterialApp(home: ConceptAnimation001Page()));
    await tester.pump();
    expect(find.text('第一次见面，该说什么？'), findsOneWidget);
    await tester.tap(find.byKey(const Key('story-skip-all')));
    await tester.pump();
    expect(find.text('故事看完啦！'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
