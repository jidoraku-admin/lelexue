import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final j = jsonDecode(
    File('../../docs/data/english-u1-concept-anim-005-voice.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;
  final lines = (j['lines'] as List).cast<Map<String, dynamic>>();
  final subs = (j['subtitles'] as List).cast<Map<String, dynamic>>();

  test('配音行：5 条，文件名唯一，均为核心句，不含第 6 镜（玩家名本地替换）', () {
    expect(lines.length, 5);
    expect(lines.map((l) => l['file']).toSet().length, 5);
    expect(lines.every((l) => l['core'] == true), isTrue);
    expect(lines.any((l) => l['shot'] == 'c5-6'), isFalse);
  });

  test('字幕：连续无重叠、总长 30–60 秒、时长与配音镜头一致', () {
    var t = 0;
    for (final s in subs) {
      expect(s['start_s'], t, reason: s['shot']);
      expect(s['end_s'] > s['start_s'], isTrue);
      t = s['end_s'] as int;
    }
    expect(t >= 30 && t <= 60, isTrue);
    for (final l in lines) {
      final s = subs.firstWhere((e) => e['shot'] == l['shot']);
      expect(s['end_s'] - s['start_s'], l['slot_s']);
      final en = (s['en'] as String).replaceAll(' / ', ' ');
      expect(en, l['text']);
    }
  });

  test('第 6 镜标记玩家名槽位；第 4 镜带用法提示', () {
    expect(
      subs.firstWhere((s) => s['shot'] == 'c5-6')['player_name_slot'],
      isTrue,
    );
    expect(subs.firstWhere((s) => s['shot'] == 'c5-4')['hint_zh'], isNotNull);
  });
}
