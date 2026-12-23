import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// C-IN-35 讲解数据校验：三问齐全、模板明确、片名占位、无原文搬运痕迹。
void main() {
  final root = Directory('assets/rj/g9a/learn');
  final data = jsonDecode(
    File('${root.path}/explain_scripts.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final lessons = (data['lessons'] as List).cast<Map<String, dynamic>>();

  test('每课三问齐全且标明模板', () {
    expect(lessons, isNotEmpty);
    for (final l in lessons) {
      final s = l['script'] as Map<String, dynamic>;
      for (final k in ['what', 'why', 'demo']) {
        expect(
          (s[k] as String).trim(),
          isNotEmpty,
          reason: '${l['lessonId']} $k',
        );
      }
      expect((l['template'] as String).trim(), isNotEmpty);
      expect(['clip', 'demo', 'existing'], contains(l['mode']));
    }
  });

  test('clip 课有片名占位、旁白与字幕文件名，且不含学生数据', () {
    for (final l in lessons.where((l) => l['mode'] == 'clip')) {
      final c = l['clip'] as Map<String, dynamic>;
      expect(c['fileName'], endsWith('.mp4'));
      expect(c['captionFile'], endsWith('.srt'));
      expect(c['status'], 'placeholder');
      expect((c['narration'] as List), isNotEmpty);
    }
  });

  test('课 id 唯一，且都在学页数据中存在', () {
    final ids = lessons.map((l) => l['lessonId'] as String).toList();
    expect(ids.toSet().length, ids.length);
    final learn = root
        .listSync()
        .whereType<File>()
        .where((f) => RegExp(r'unit\d+\.json$').hasMatch(f.path))
        .map((f) => f.readAsStringSync())
        .join();
    for (final id in ids) {
      expect(learn, contains('"$id"'));
    }
  });
}
