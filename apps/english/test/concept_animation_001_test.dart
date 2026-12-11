import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/concept_animation_001.dart';
import 'package:lelexue_english/domain/story_player.dart';

void main() {
  test('问候时段动画 50 秒且通过验收', () {
    expect(concept001Segment.total, const Duration(seconds: 50));
    expect(validateConcept001(concept001Segment), isEmpty);
  });

  test('字幕与配音数据文件的台词、时长一致', () {
    final j = jsonDecode(
      File('../../docs/data/english-u1-concept-anim-001-voice.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    final subs = (j['subtitles'] as List).cast<Map<String, dynamic>>();
    expect(subs.length, concept001Segment.cues.length);
    for (var i = 0; i < subs.length; i++) {
      final cue = concept001Segment.cues[i];
      expect(cue.shot, subs[i]['shot']);
      expect(cue.zh, subs[i]['zh']);
      expect(cue.en, subs[i]['en'] ?? '');
      expect(cue.duration.inSeconds, subs[i]['end_s'] - subs[i]['start_s']);
    }
  });

  test('超长、不可跳过被发现', () {
    const long = StorySegment(
      title: 'x',
      cues: [SubtitleCue(shot: 'a', duration: Duration(seconds: 90), zh: 'b')],
    );
    expect(validateConcept001(long, skippable: false).length, 2);
  });

  test('播放器可创建', () {
    expect(createConcept001Player(), isA<StoryPlayer>());
  });
}
