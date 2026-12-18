import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/story_repository.dart';

/// EN-T-271：PEP 三上第 2–6 单元故事开场数据校验（决定 0082、0043）。
void main() {
  for (var n = 2; n <= 6; n++) {
    test('Unit $n 开场：1 段、镜头号唯一、字幕齐全、时长 20–40 秒、无精通版问候', () {
      final raw = File(
        'assets/data/pep/story_open_u$n.json',
      ).readAsStringSync();
      final j = jsonDecode(raw) as Map<String, dynamic>;
      expect(j['unit'], n);
      final segs = StoryRepository.parse(raw);
      expect(segs.length, 1);
      final shots = segs.single.cues;
      expect(shots.map((c) => c.shot).toSet().length, shots.length);
      for (final c in shots) {
        expect(c.zh, isNotEmpty, reason: c.shot);
        expect(c.shot, startsWith('o$n-'));
        expect(File(StoryRepository.artPath(c.shot)).existsSync(), isTrue,
            reason: c.shot);
      }
      expect(segs.single.total.inSeconds, inInclusiveRange(20, 40));
      final en = shots.map((c) => c.en).join(' ');
      expect(en, isNotEmpty);
      expect(en, isNot(contains('Good morning')));
    });
  }
}
