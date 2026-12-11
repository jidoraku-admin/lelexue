import 'dart:convert';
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

  test('配音路径与 manifest 的文件名一致，开场镜无配音', () {
    final lines =
        (jsonDecode(
              File(
                '../../docs/data/english-u1-concept-anim-002-voice.json',
              ).readAsStringSync(),
            )
            as Map)['lines']
        as List;
    for (final l in lines) {
      expect(
        ConceptAnimation002Page.voicePath(l['shot'] as String),
        'voice/concept/002/${l['file']}',
      );
    }
    expect(ConceptAnimation002Page.voicePath('c2-1'), isNull);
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
