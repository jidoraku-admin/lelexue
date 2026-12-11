import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/concept_animation_003.dart';
import 'package:lelexue_english/domain/story_player.dart';

void main() {
  test('打招呼动画 45 秒且通过验收', () {
    expect(concept003Segment.total, const Duration(seconds: 45));
    expect(validateConcept003(concept003Segment), isEmpty);
  });

  test('字幕与配音数据文件的台词、时长一致', () {
    final j =
        jsonDecode(
              File(
                '../../docs/data/english-u1-concept-anim-003-voice.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    final subs = (j['subtitles'] as List).cast<Map<String, dynamic>>();
    expect(subs.length, concept003Segment.cues.length);
    for (var i = 0; i < subs.length; i++) {
      final cue = concept003Segment.cues[i];
      expect(cue.shot, subs[i]['shot']);
      expect(cue.zh, subs[i]['zh']);
      expect(cue.en, subs[i]['en'] ?? '');
      expect(cue.duration.inSeconds, subs[i]['end_s'] - subs[i]['start_s']);
    }
    expect(subs[3]['hint_zh'], conceptHi003Hint);
  });

  test('超长、不可跳过被发现', () {
    const long = StorySegment(
      title: 'x',
      cues: [SubtitleCue(shot: 'a', duration: Duration(seconds: 90), zh: 'b')],
    );
    expect(validateConcept003(long, skippable: false).length, 2);
  });

  test('播放器可创建', () {
    expect(createConcept003Player(), isA<StoryPlayer>());
  });
}
