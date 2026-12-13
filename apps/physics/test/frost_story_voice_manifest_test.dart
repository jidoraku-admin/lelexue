// PH-306 配音稿清单与分镜数据一致性核对（Refs #5 #2859）。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/story/frost_story.dart';

void main() {
  final raw = File('../../docs/data/physics-ch3-voice-manifest.json').readAsStringSync();
  final lines = (jsonDecode(raw)['lines'] as List).cast<Map<String, dynamic>>();

  test('清单覆盖全部 20 个镜头，台词与字幕一致', () {
    final shots = {
      for (final s in frostStory)
        for (final sh in s.shots) sh.state.toLowerCase(): sh,
    };
    expect(lines.length, shots.length);
    for (final l in lines) {
      final sh = shots[l['id']];
      expect(sh, isNotNull, reason: '${l['id']} 无对应镜头');
      expect(l['text'], sh!.subtitle, reason: l['id'] as String);
      expect(l['max_seconds'] as int, lessThanOrEqualTo(sh.seconds), reason: l['id'] as String);
    }
  });
}
