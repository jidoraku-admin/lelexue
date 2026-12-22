import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// EN-T-335：PEP 三上 Reading time 六篇自写短阅读数据校验（决定 0085）。
void main() {
  final d =
      jsonDecode(File('assets/learn/pep/reading_time.json').readAsStringSync())
          as Map<String, dynamic>;
  final ps = (d['passages'] as List).cast<Map<String, dynamic>>();

  test('文件头与六篇页码', () {
    expect(d['edition'], 'pep');
    expect(d['volume'], 'g3a');
    expect(['ai', 'human'], contains(d['authored_by']));
    expect(ps.map((p) => p['textbookPage']), [12, 24, 36, 48, 60, 72]);
  });

  test('每篇有句子、关键词出现在正文、题目答案有效', () {
    for (final p in ps) {
      final text = (p['sentences'] as List).join(' ').toLowerCase();
      expect((p['sentences'] as List).length, inInclusiveRange(4, 8));
      for (final k in (p['keyWords'] as List).cast<String>()) {
        expect(text.contains(k.toLowerCase()), isTrue,
            reason: 'passage $k');
      }
      for (final q in (p['questions'] as List).cast<Map<String, dynamic>>()) {
        final n = (q['options'] as List).length;
        expect(q['answer'] as int, inInclusiveRange(0, n - 1));
      }
    }
  });
}
