import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// EN-T-265：PEP 三上 Unit 1 每课学习数据校验（决定 0081、0082）。
void main() {
  final learn = jsonDecode(
    File('assets/learn/pep/unit1.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final lessons = (learn['lessons'] as List).cast<Map<String, dynamic>>();
  final art = Directory('assets/art/pep/words')
      .listSync()
      .map((e) => e.uri.pathSegments.last.replaceAll('.svg', ''))
      .toSet();

  test('文件头标 source、authored_by、版本与册', () {
    expect((learn['source'] as String).trim(), isNotEmpty);
    expect(['ai', 'human'], contains(learn['authored_by']));
    expect(learn['edition'], 'pep');
    expect(learn['volume'], 'g3a');
    expect(learn['unit'], 'Unit 1');
  });

  test('三课各有 3–6 屏，要点 3–5 条且不超过 30 字', () {
    expect(lessons.map((l) => l['lessonId']), [
      'u1-a',
      'u1-b',
      'u1-c',
      'u1-d',
      'u1-e',
    ]);
    for (final l in lessons) {
      expect((l['screens'] as List).length, inInclusiveRange(3, 6));
      final kp = (l['keyPoints'] as List).cast<String>();
      expect(kp.length, inInclusiveRange(3, 5));
      for (final p in kp) {
        expect(p.runes.length, lessThanOrEqualTo(30), reason: p);
      }
    }
  });

  test('屏类型合法，单词屏最多 5 词，词都有 PEP 词图', () {
    for (final l in lessons) {
      for (final s in (l['screens'] as List).cast<Map<String, dynamic>>()) {
        expect(['scene', 'vocab', 'pattern', 'check'], contains(s['type']));
        expect((s['text'] as String).trim(), isNotEmpty);
        final ws = ((s['words'] ?? []) as List).cast<String>();
        if (s['type'] == 'vocab') {
          expect(ws.length, inInclusiveRange(1, 5));
        }
        for (final w in ws) {
          expect(art, contains(w), reason: '缺词图：$w');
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
    expect(
      File('assets/learn/pep/unit1.json').readAsStringSync(),
      isNot(contains('source-texts')),
    );
  });
}
