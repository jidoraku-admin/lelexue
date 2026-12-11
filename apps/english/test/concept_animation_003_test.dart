import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/concept_animation_002.dart'
    show validateConcept;
import 'package:lelexue_english/domain/concept_animation_003.dart';
import 'package:lelexue_english/domain/story_player.dart';

void main() {
  test('打招呼动画 45 秒且通过验收', () {
    expect(concept003Segment.total, const Duration(seconds: 45));
    expect(validateConcept(concept003Segment), isEmpty);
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
    // 配音行文本与对应字幕一致；第 1 镜无台词，不配音。
    final lines = (j['lines'] as List).cast<Map<String, dynamic>>();
    for (final l in lines) {
      final cue = concept003Segment.cues.firstWhere((c) => c.shot == l['shot']);
      expect(cue.en.replaceAll(' / ', ' '), l['text']);
    }
    expect(lines.any((l) => l['shot'] == 'c3-1'), isFalse);
  });

  test('播放器可创建', () {
    expect(createConcept003Player(), isA<StoryPlayer>());
  });
}
