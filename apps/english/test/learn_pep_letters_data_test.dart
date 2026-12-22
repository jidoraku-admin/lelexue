import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// EN-T-335：PEP 三上 Letters and sounds 六页（26 个字母）数据校验（决定 0085）。
void main() {
  final d =
      jsonDecode(File('assets/learn/pep/letters.json').readAsStringSync())
          as Map<String, dynamic>;
  final pages = (d['pages'] as List).cast<Map<String, dynamic>>();

  test('文件头与六页页码', () {
    expect(d['edition'], 'pep');
    expect(d['volume'], 'g3a');
    expect(['ai', 'human'], contains(d['authored_by']));
    expect(pages.map((p) => p['textbookPage']), [6, 18, 30, 42, 54, 66]);
  });

  test('六页合计覆盖 26 个字母，每个字母有首音与例词', () {
    final all = <String>[];
    for (final p in pages) {
      for (final l in (p['letters'] as List).cast<Map<String, dynamic>>()) {
        all.add(l['lower'] as String);
        expect((l['sound'] as String).isNotEmpty, isTrue);
        expect(l['words'] as List, isNotEmpty);
      }
    }
    expect(all.join(), 'abcdefghijklmnopqrstuvwxyz');
  });

  test('听首音题答案有效，读词与书写不为空', () {
    for (final p in pages) {
      expect(p['readWords'] as List, isNotEmpty);
      expect(p['writing'] as List, isNotEmpty);
      for (final q
          in (p['listenFirstSound'] as List).cast<Map<String, dynamic>>()) {
        final opts = (q['options'] as List).cast<String>();
        final a = q['answer'] as int;
        expect(a, inInclusiveRange(0, opts.length - 1));
        expect((q['word'] as String).toLowerCase()[0], opts[a]);
      }
    }
  });
}
