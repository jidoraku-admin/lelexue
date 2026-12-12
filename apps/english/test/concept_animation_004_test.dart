import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/concept_animation_002.dart'
    show validateConcept;
import 'package:lelexue_english/domain/concept_animation_004.dart';
import 'package:lelexue_english/domain/story_player.dart';

void main() {
  test('询问名字动画 50 秒且通过验收', () {
    expect(concept004Segment.total, const Duration(seconds: 50));
    expect(validateConcept(concept004Segment), isEmpty);
  });

  test('字幕与配音数据文件的台词、时长一致', () {
    final j =
        jsonDecode(
              File(
                '../../docs/data/english-u1-concept-anim-004-voice.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    final subs = (j['subtitles'] as List).cast<Map<String, dynamic>>();
    expect(subs.length, concept004Segment.cues.length);
    for (var i = 0; i < subs.length; i++) {
      final cue = concept004Segment.cues[i];
      expect(cue.shot, subs[i]['shot']);
      expect(cue.zh, subs[i]['zh']);
      expect(cue.en, subs[i]['en'] ?? '');
      expect(cue.duration.inSeconds, subs[i]['end_s'] - subs[i]['start_s']);
    }
    // 配音行文本与对应字幕一致；第 6 镜点按重播复用其他镜音频，不另录。
    final lines = (j['lines'] as List).cast<Map<String, dynamic>>();
    for (final l in lines) {
      final cue = concept004Segment.cues.firstWhere((c) => c.shot == l['shot']);
      expect(cue.en.replaceAll(' / ', ' '), l['text']);
    }
    expect(lines.any((l) => l['shot'] == 'c4-6'), isFalse);
  });

  test('播放器可创建', () {
    expect(createConcept004Player(), isA<StoryPlayer>());
  });
}
