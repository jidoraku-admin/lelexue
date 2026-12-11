import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/opening_animation.dart';

void main() {
  final j =
      jsonDecode(
            File('../../docs/data/english-opening-voice.json').readAsStringSync(),
          )
          as Map<String, dynamic>;
  final lines = (j['lines'] as List).cast<Map<String, dynamic>>();

  test('配音 manifest 与开场分镜逐镜对应（玩家名除外）', () {
    final cues = openingSegment.cues;
    expect(lines.length, cues.length);
    for (var i = 0; i < cues.length; i++) {
      expect(lines[i]['shot'], cues[i].shot);
      expect(lines[i]['slot_s'], cues[i].duration.inSeconds);
      expect(
        cues[i].en.replaceAll(', {name}', ''),
        lines[i]['text'],
        reason: cues[i].shot,
      );
      expect(lines[i]['file'], '${cues[i].shot}.mp3');
    }
  });

  test('配音文本不含玩家名占位符，文件名唯一', () {
    expect(lines.any((l) => (l['text'] as String).contains('{')), isFalse);
    expect(lines.map((l) => l['file']).toSet().length, lines.length);
  });
}
