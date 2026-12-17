import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';

// MA-46-c：第一单元学习数据校验（测试运行目录为 apps/math）。
const _path = 'assets/pep/g3a/learn/unit01.json';
const _types = {'scene', 'demo', 'method', 'check', 'keypoints'};

void main() {
  final data =
      jsonDecode(File(_path).readAsStringSync()) as Map<String, dynamic>;
  final lessons = (data['lessons'] as List).cast<Map<String, dynamic>>();

  test('文件头标 source 与 authored_by（0048）', () {
    expect((data['source'] as String).isNotEmpty, isTrue);
    expect(['ai', 'human'], contains(data['authored_by']));
  });

  test('第 1 单元每课都有学习数据，lessonId 对齐课表', () {
    final expected = [
      for (final l in mathLessonManifest.where((l) => l.unitNo == 1))
        'math.g3.v1.u01.l${l.lessonNo.toString().padLeft(2, '0')}',
    ];
    expect(lessons.map((l) => l['lessonId']).toList(), expected);
  });

  test('每课 3–6 屏、类型合法、最后一屏是本课要点', () {
    for (final l in lessons) {
      final screens = (l['screens'] as List).cast<Map<String, dynamic>>();
      expect(
        screens.length,
        inInclusiveRange(3, 6),
        reason: '${l['lessonId']}',
      );
      expect(screens.every((s) => _types.contains(s['type'])), isTrue);
      expect(screens.last['type'], 'keypoints');
      expect(screens.every((s) => (s['text'] as String).isNotEmpty), isTrue);
    }
  });

  test('本课要点 3–5 条、每条不超过 30 字', () {
    for (final l in lessons) {
      final kp = (l['screens'] as List).last['keyPoints'] as List;
      expect(kp.length, inInclusiveRange(3, 5), reason: '${l['lessonId']}');
      for (final k in kp) {
        expect((k as String).runes.length, lessThanOrEqualTo(30), reason: k);
      }
    }
  });

  test('小检查：答案下标有效，replayScreen 指向本课前面的屏', () {
    for (final l in lessons) {
      final screens = (l['screens'] as List).cast<Map<String, dynamic>>();
      for (var i = 0; i < screens.length; i++) {
        if (screens[i]['type'] != 'check') continue;
        final c = screens[i]['check'] as Map<String, dynamic>;
        final opts = c['options'] as List;
        expect(c['answer'] as int, inInclusiveRange(0, opts.length - 1));
        expect(c['replayScreen'] as int, inInclusiveRange(0, i - 1));
      }
    }
  });
}
