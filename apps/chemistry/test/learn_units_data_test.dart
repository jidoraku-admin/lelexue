import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/lessons.dart';
import 'package:lelexue_chemistry/learn/learn_data.dart';

// C-IN-14：第 2–7 单元学习数据校验（测试运行目录为 apps/chemistry）。
const _types = {'phenomenon', 'labdemo', 'card', 'check', 'keypoints'};

void main() {
  for (var unit = 2; unit <= 7; unit++) {
    group('第 $unit 单元学习数据', () {
      final raw = File(learnAssetPath(unit)).readAsStringSync();
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final lessons = (data['lessons'] as List).cast<Map<String, dynamic>>();

      test('文件头标 source 与 authored_by（0048）', () {
        expect((data['source'] as String).isNotEmpty, isTrue);
        expect(['ai', 'human'], contains(data['authored_by']));
        expect(data['unit'], unit);
      });

      test('每个「课题」课都有学习数据，lessonId 对齐课表', () {
        final expected = [
          for (final l in chemistryLessons)
            if (l.unit == unit && l.kind == LessonKind.lesson)
              'chemistry.g9.v1.${l.id}',
        ];
        expect(lessons.map((l) => l['lessonId']).toList(), expected);
      });

      test('3–6 屏、类型合法、最后一屏是本课题要点', () {
        for (final l in lessons) {
          final screens = (l['screens'] as List).cast<Map<String, dynamic>>();
          expect(screens.length, inInclusiveRange(3, 6));
          expect(screens.every((s) => _types.contains(s['type'])), isTrue);
          expect(screens.last['type'], 'keypoints');
          expect(screens.every((s) => (s['text'] as String).isNotEmpty), isTrue);
        }
      });

      test('要点 3–5 条、每条不超过 40 字', () {
        for (final l in lessons) {
          final kp = (l['screens'] as List).last['keyPoints'] as List;
          expect(kp.length, inInclusiveRange(3, 5), reason: '${l['lessonId']}');
          for (final k in kp) {
            expect((k as String).runes.length, lessThanOrEqualTo(40), reason: k);
          }
        }
      });

      test('小检查：答案下标有效，replayScreen 指向前面的屏', () {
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

      test('能被 parseLearnUnit 解析', () {
        final parsed = parseLearnUnit(raw);
        expect(parsed.length, lessons.length);
      });
    });
  }
}
