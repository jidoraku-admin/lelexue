import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Unit 2–6 每课学习数据校验（EN-T-246，口径同 EN-T-245，
/// 依据 docs/product/english-learn-first-design.md 第 2 节）。
void main() {
  for (var n = 2; n <= 6; n++) {
    group('Unit $n 学习数据', () {
      final raw = File('assets/learn/pep/unit$n.json').readAsStringSync();
      final learn = jsonDecode(raw) as Map<String, dynamic>;
      final unit = jsonDecode(
        File('assets/data/pep/unit$n.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final vocab = {
        for (final w in unit['words'] as List) (w as Map)['en'] as String,
      };
      final lessons = (learn['lessons'] as List).cast<Map<String, dynamic>>();

      test('文件头标 source 与 authored_by（0048）', () {
        expect((learn['source'] as String).trim(), isNotEmpty);
        expect(['ai', 'human'], contains(learn['authored_by']));
        expect(learn['unit'], 'Unit $n');
      });

      test('三课各有学习数据，课号一致', () {
        expect(lessons.map((l) => l['lessonId']), [
          'u$n-a',
          'u$n-b',
          'u$n-c',
          if (n == 2) 'u2-d',
          if (n == 3) 'u3-d',
          if (n == 4) 'u4-d',
          if (n == 5) 'u5-d',
          if (n == 6) 'u6-d',
        ]);
        for (final l in lessons) {
          expect((l['screens'] as List).length, inInclusiveRange(3, 6));
        }
      });

      test('要点 3–5 条，每条不超过 30 字', () {
        for (final l in lessons) {
          final kp = (l['keyPoints'] as List).cast<String>();
          expect(kp.length, inInclusiveRange(3, 5), reason: '${l['lessonId']}');
          for (final p in kp) {
            expect(p.runes.length, lessThanOrEqualTo(30), reason: p);
          }
        }
      });

      test('屏类型合法，单词屏最多 5 词，引用的词都在本单元词表里', () {
        for (final l in lessons) {
          for (final s in (l['screens'] as List).cast<Map<String, dynamic>>()) {
            expect(['scene', 'vocab', 'pattern', 'check'], contains(s['type']));
            expect((s['text'] as String).trim(), isNotEmpty);
            final ws = ((s['words'] ?? []) as List).cast<String>();
            if (s['type'] == 'vocab') {
              expect(ws.length, inInclusiveRange(1, 5));
            }
            for (final w in ws) {
              expect(vocab, contains(w), reason: '${l['lessonId']} $w');
            }
          }
        }
      });

      test('小检查：答案下标有效，回看屏存在', () {
        for (final l in lessons) {
          final screens = (l['screens'] as List).cast<Map<String, dynamic>>();
          final checks = screens.where((s) => s['type'] == 'check');
          expect(checks, isNotEmpty);
          for (final c in checks) {
            final ck = c['check'] as Map<String, dynamic>;
            final opts = ck['options'] as List;
            expect(ck['answer'], inInclusiveRange(0, opts.length - 1));
            expect(ck['replayScreen'], inInclusiveRange(0, screens.length - 1));
          }
        }
      });

      test('不引用课本原文目录', () {
        expect(raw, isNot(contains('source-texts')));
      });
    });
  }
}
