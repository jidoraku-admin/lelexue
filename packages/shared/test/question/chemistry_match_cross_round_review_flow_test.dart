import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// S-14-f：化学第三至七单元 match 题跨轮不重复核对。
/// 同一单元内各轮的术语集合互不相同，且同一术语不在多轮重复出现。
/// 只读 docs/data，不改化学目录。
void main() {
  group('化学 match 跨轮不重复', () {
    for (var u = 3; u <= 7; u++) {
      test('第$u单元 match', () {
        final j = jsonDecode(
                File('../../docs/data/chemistry-u$u-match.json')
                    .readAsStringSync())
            as Map;
        final rounds = (j['rounds'] as List).cast<Map>();
        final sets = <String>{};
        final terms = <String>[];
        for (final r in rounds) {
          final ts = <String>[
            for (final i in (r['items'] as List).cast<Map>())
              i['term'].toString().trim()
          ]..sort();
          expect(sets.add(ts.join('|')), isTrue, reason: '轮次术语集合重复');
          terms.addAll(ts);
        }
        expect(terms.toSet().length, terms.length, reason: '术语跨轮重复');
        for (final k in ['meaning', 'explanation']) {
          final vals = [
            for (final r in rounds)
              for (final i in (r['items'] as List).cast<Map>())
                i[k].toString().trim()
          ];
          expect(vals.toSet().length, vals.length, reason: '$k 跨轮重复');
        }
      });
    }
  });
}
