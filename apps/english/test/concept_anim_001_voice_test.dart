import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final j = jsonDecode(
    File('../../docs/data/english-u1-concept-anim-001-voice.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;
  final lines = (j['lines'] as List).cast<Map<String, dynamic>>();
  final subs = (j['subtitles'] as List).cast<Map<String, dynamic>>();

  test('配音行：2 句核心句 + 1 条串读（PEP Nice to meet you），文件名唯一', () {
    expect(lines.length, 3);
    expect(lines.map((l) => l['file']).toSet().length, 3);
    expect(lines.take(2).map((l) => l['text']), [
      'Nice to meet you!',
      'Nice to meet you, too!',
    ]);
  });

  test('字幕：连续无重叠、总长 30–60 秒、覆盖对应配音', () {
    var t = 0;
    for (final s in subs) {
      expect(s['start_s'], t, reason: s['shot']);
      expect(s['end_s'] > s['start_s'], isTrue);
      t = s['end_s'] as int;
    }
    expect(t >= 30 && t <= 60, isTrue);
    for (final l in lines) {
      final s = subs.firstWhere((e) => e['shot'] == l['shot']);
      expect(s['en'], l['text']);
      expect(s['end_s'] - s['start_s'], l['slot_s']);
    }
  });

  test('第 3 镜带 too 用法提示', () {
    expect(subs.firstWhere((s) => s['shot'] == 'c1-3')['hint_zh'], isNotNull);
  });
}
