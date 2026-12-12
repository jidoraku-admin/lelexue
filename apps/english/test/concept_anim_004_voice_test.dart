import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final j = jsonDecode(
    File('../../docs/data/english-u1-concept-anim-004-voice.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;
  final lines = (j['lines'] as List).cast<Map<String, dynamic>>();
  final subs = (j['subtitles'] as List).cast<Map<String, dynamic>>();

  test('配音行：5 条，文件名唯一，第 6 镜（点按重播）不另录', () {
    expect(lines.length, 5);
    expect(lines.map((l) => l['file']).toSet().length, 5);
    expect(lines.any((l) => l['shot'] == 'c4-6'), isFalse);
    expect(lines.where((l) => l['core'] == true).length, 3);
  });

  test('核心句均为 What is your name 缩写句', () {
    for (final l in lines.where((l) => l['core'] == true)) {
      expect(l['text'], "What's your name?");
    }
  });

  test('字幕：连续无重叠、总长 30–60 秒', () {
    var t = 0;
    for (final s in subs) {
      expect(s['start_s'], t, reason: s['shot']);
      expect(s['end_s'] > s['start_s'], isTrue);
      t = s['end_s'] as int;
    }
    expect(t >= 30 && t <= 60, isTrue);
  });

  test('每条配音有对应字幕，英文一致且时段不短于配音时长', () {
    for (final l in lines) {
      final s = subs.firstWhere((e) => e['shot'] == l['shot']);
      final en = (s['en'] as String).replaceAll(' / ', ' ');
      expect(en, l['text'], reason: l['shot']);
      expect(
        s['end_s'] - s['start_s'] >= l['slot_s'] - 1,
        isTrue,
        reason: l['shot'],
      );
    }
  });

  test('第 3 镜带用法提示', () {
    expect(subs.firstWhere((s) => s['shot'] == 'c4-3')['hint_zh'], isNotNull);
  });
}
