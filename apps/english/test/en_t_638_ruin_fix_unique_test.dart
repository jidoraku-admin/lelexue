import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/ruin_fix_round.dart';

// EN-T-638：遗迹修复缺句必须唯一——一块石板里两个缺句不能都是「Yes/No 开头」的答句
// （它们能互换），候选句也不能是石板上已有的句子。
void main() {
  final json = jsonDecode(
    File('assets/data/pep/ruin_fix.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  for (var n = 1; n <= 6; n++) {
    test('unit$n：缺句唯一，没有可互换的两空', () {
      final slabs = ruinSlabsFromJson(json, 'unit$n');
      expect(slabs.length, greaterThanOrEqualTo(3));
      for (final s in slabs) {
        final gapLines = [for (final g in s.gaps) s.lines[g]];
        final answers = gapLines
            .where((l) => RegExp(r'^(Yes|No)\b').hasMatch(l))
            .length;
        expect(answers, lessThan(2), reason: '${s.id} 两个缺句都是 Yes/No 答句，可互换');
        expect(gapLines.toSet().length, gapLines.length, reason: s.id);
        for (final d in s.distractors) {
          expect(s.lines.contains(d), isFalse, reason: '${s.id} $d');
        }
      }
    });
  }
}
