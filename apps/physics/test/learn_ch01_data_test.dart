import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// PH-IN-16：第一章学习数据校验（测试运行目录为 apps/physics）。
const _path = 'assets/pep/g8a/learn/ch01.json';
const _types = {'phenomenon', 'sim', 'card', 'check', 'keypoints'};

void main() {
  final data = jsonDecode(File(_path).readAsStringSync()) as Map<String, dynamic>;
  final lessons = (data['lessons'] as List).cast<Map<String, dynamic>>();

  test('文件头标 source 与 authored_by（0048）', () {
    expect((data['source'] as String).isNotEmpty, isTrue);
    expect(['ai', 'human'], contains(data['authored_by']));
  });

  test('第 1 章 4 节每课都有学习数据', () {
    expect(lessons.map((l) => l['lessonId']).toList(), ['ch01-l1', 'ch01-l2', 'ch01-l3', 'ch01-l4']);
  });

  test('每课 3–6 屏、类型合法、最后一屏是本节要点', () {
    for (final l in lessons) {
      final screens = (l['screens'] as List).cast<Map<String, dynamic>>();
      expect(screens.length, inInclusiveRange(3, 6), reason: '${l['lessonId']}');
      expect(screens.every((s) => _types.contains(s['type'])), isTrue);
      expect(screens.last['type'], 'keypoints');
      expect(screens.every((s) => (s['text'] as String).isNotEmpty), isTrue);
    }
  });

  test('本节要点 3–5 条、每条不超过 40 字', () {
    for (final l in lessons) {
      final kp = (l['screens'] as List).last['keyPoints'] as List;
      expect(kp.length, inInclusiveRange(3, 5), reason: '${l['lessonId']}');
      for (final k in kp) {
        expect((k as String).runes.length, lessThanOrEqualTo(40), reason: k);
      }
    }
  });

  test('小检查：答案下标有效，replayScreen 指向本课前面的屏', () {
    for (final l in lessons) {
      final screens = (l['screens'] as List).cast<Map<String, dynamic>>();
      for (var i = 0; i < screens.length; i++) {
        if (screens[i]['type'] != 'check') continue;
        final c = screens[i]['check'] as Map<String, dynamic>;
        expect(c['answer'] as int, inInclusiveRange(0, (c['options'] as List).length - 1));
        expect(c['replayScreen'] as int, inInclusiveRange(0, i - 1));
      }
    }
  });

  test('第 1 节不含已删除的停表读分钟要点', () {
    expect(jsonEncode(lessons.first).contains('小表盘'), isFalse);
  });
}
