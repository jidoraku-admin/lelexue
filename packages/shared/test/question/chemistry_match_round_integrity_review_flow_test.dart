import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// S-14-f：化学第三至七单元 match 题每轮完整性核对。
/// 每轮 term、meaning 不重复且非空，解析非空；usesDisplayOrder（若有）
/// 必须是 0..n-1 的排列。只读 docs/data，不改化学目录。
void main() {
  group('化学 match 每轮完整性', () {
    for (var u = 3; u <= 7; u++) {
      test('第$u单元 match', () {
        final j = jsonDecode(
                File('../../docs/data/chemistry-u$u-match.json')
                    .readAsStringSync())
            as Map;
        final rounds = (j['rounds'] as List).cast<Map>();
        expect(rounds, isNotEmpty);
        for (final r in rounds) {
          final items = (r['items'] as List).cast<Map>();
          expect(items.length, greaterThanOrEqualTo(2));
          for (final k in ['term', 'meaning', 'explanation']) {
            final vals = [for (final i in items) '${i[k]}'.trim()];
            expect(vals.every((s) => s.isNotEmpty), isTrue, reason: k);
            if (k != 'explanation') {
              expect(vals.toSet().length, vals.length, reason: '$k 重复');
            }
          }
          final order = r['usesDisplayOrder'];
          if (order != null) {
            final o = (order as List).cast<int>().toList()..sort();
            expect(o, List.generate(items.length, (i) => i));
          }
        }
      });
    }
  });
}
