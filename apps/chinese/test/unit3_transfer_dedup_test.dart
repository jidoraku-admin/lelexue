import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-166：unit3 举一反三不得再有审计报告 2.3 列出的近重复题。
void main() {
  test('unit3 举一反三：报告 2.3 近重复题已删，且无相同句子', () {
    final src = jsonDecode(
            File('assets/tongbian/g3a/chinese-unit3.json').readAsStringSync())
        as Map<String, dynamic>;
    final qs = ((src['stepTransfer'] as Map)['questions'] as List)
        .cast<Map<String, dynamic>>();
    final ids = qs.map((q) => q['id']).toSet();
    const dropped = ['tr6', 'tr9', 'tr26', 'tr29'];
    for (final id in dropped) {
      expect(ids.contains(id), isFalse, reason: id);
    }
    expect(qs.map((q) => q['sentence']).toSet().length, qs.length);
    expect(qs.length, greaterThanOrEqualTo(20));
  });
}
