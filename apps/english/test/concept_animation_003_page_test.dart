import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/concept_animation_003.dart';
import 'package:lelexue_english/ui/concept_animation_003_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('打招呼 6 镜都有场景图', () {
    for (final c in concept003Segment.cues) {
      expect(
        File(ConceptAnimation003Page.artPath(c.shot)).existsSync(),
        isTrue,
        reason: c.shot,
      );
    }
  });

  test('配音路径与 manifest 的文件名一致，开场镜无配音', () {
    final lines =
        (jsonDecode(
              File(
                '../../docs/data/english-u1-concept-anim-003-voice.json',
              ).readAsStringSync(),
            )
            as Map)['lines']
        as List;
    for (final l in lines) {
      expect(
        ConceptAnimation003Page.voicePath(l['shot'] as String),
        'voice/concept/003/${l['file']}',
      );
    }
    expect(ConceptAnimation003Page.voicePath('c3-1'), isNull);
  });

  testWidgets('打招呼页：显示字幕，可跳过', (tester) async {
    SpeechPlayer.enabled = false;
    await tester.pumpWidget(
      const MaterialApp(home: ConceptAnimation003Page(playerName: 'Amy')),
    );
    await tester.pump();
    expect(find.text('见到别人，怎么打招呼？'), findsOneWidget);
    await tester.tap(find.byKey(const Key('story-skip-all')));
    await tester.pump();
    expect(find.text('故事看完啦！'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
