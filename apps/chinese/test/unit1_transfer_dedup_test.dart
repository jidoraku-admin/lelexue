import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-166：unit1 举一反三不得再有审计报告 2.3 列出的重复题（同句同义的备选已删）。
void main() {
  test('unit1 举一反三：报告 2.3 重复题已删，且无相同句子', () {
    final src = jsonDecode(
            File('assets/tongbian/g3a/chinese-unit1.json').readAsStringSync())
        as Map<String, dynamic>;
    final qs = ((src['stepTransfer'] as Map)['questions'] as List)
        .cast<Map<String, dynamic>>();
    final ids = qs.map((q) => q['id']).toSet();
    const dropped = [
      'tr11', 'tr15', 'tr16', 'tr19', 'tr21', 'tr24', 'tr27', 'tr28',
    ];
    for (final id in dropped) {
      expect(ids.contains(id), isFalse, reason: id);
    }
    expect(qs.map((q) => q['sentence']).toSet().length, qs.length);
    expect(qs.length, greaterThanOrEqualTo(20));
  });
}
