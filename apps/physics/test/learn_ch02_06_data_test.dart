import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/lessons.dart';

// PH-IN-17：第 2–6 章学习数据校验（测试运行目录为 apps/physics）。
const _types = {'phenomenon', 'sim', 'card', 'check', 'keypoints'};

String _id(Map<String, dynamic> l) => l['lessonId'] as String;

void main() {
  final cat = PhysicsCatalog.parse(
    File('assets/pep/g8a/catalog.json').readAsStringSync(),
  );
  for (var ch = 2; ch <= 6; ch++) {
    final name = 'ch${ch.toString().padLeft(2, '0')}';
    group('第 $ch 章学习数据', () {
      final data =
          jsonDecode(File('assets/learn/$name.json').readAsStringSync())
              as Map<String, dynamic>;
      final lessons = (data['lessons'] as List).cast<Map<String, dynamic>>();

      test('文件头标 source 与 authored_by（0048）', () {
        expect((data['source'] as String).isNotEmpty, isTrue);
        expect(['ai', 'human'], contains(data['authored_by']));
        expect(data['chapter'], ch);
      });

      test('每节都有学习数据', () {
        expect(lessons.map(_id).toList(), [
          for (var i = 1; i <= cat.lessonCount(ch); i++)
            lessonKey(ch, i),
        ]);
      });

      test('每课 3–6 屏、类型合法、最后一屏是本节要点', () {
        for (final l in lessons) {
          final screens = (l['screens'] as List).cast<Map<String, dynamic>>();
          expect(screens.length, inInclusiveRange(3, 6), reason: _id(l));
          expect(screens.every((s) => _types.contains(s['type'])), isTrue);
          expect(screens.last['type'], 'keypoints');
          expect(screens.every((s) => (s['text'] as String).isNotEmpty), isTrue);
        }
      });

      test('本节要点 3–5 条、每条不超过 40 字', () {
        for (final l in lessons) {
          final kp = (l['screens'] as List).last['keyPoints'] as List;
          expect(kp.length, inInclusiveRange(3, 5), reason: _id(l));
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
            expect(c['answer'] as int,
                inInclusiveRange(0, (c['options'] as List).length - 1));
            expect(c['replayScreen'] as int, inInclusiveRange(0, i - 1));
          }
        }
      });
    });
  }
}
