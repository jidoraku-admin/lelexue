import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-166：unit4 举一反三不得再有审计报告 2.3 列出的与句中选词重复的题。
void main() {
  test('unit4 句中选词：报告 2.3 近重复 4 题已删', () {
    final src = jsonDecode(
            File('assets/tongbian/g3a/chinese-unit4.json').readAsStringSync())
        as Map<String, dynamic>;
    final ids = ((src['stepSentenceFill'] as Map)['questions'] as List)
        .map((q) => (q as Map)['id'])
        .toSet();
    for (final id in ['sfw28', 'sfw70', 'sfw23', 'sfx30']) {
      expect(ids.contains(id), isFalse, reason: id);
    }
  });
  test('unit4 举一反三：报告 2.3 近重复题已删，且无相同句子', () {
    final src = jsonDecode(
            File('assets/tongbian/g3a/chinese-unit4.json').readAsStringSync())
        as Map<String, dynamic>;
    final qs = ((src['stepTransfer'] as Map)['questions'] as List)
        .cast<Map<String, dynamic>>();
    final ids = qs.map((q) => q['id']).toSet();
    for (final id in ['tr5', 'tr7', 'tr19', 'tr23']) {
      expect(ids.contains(id), isFalse, reason: id);
    }
    expect(qs.map((q) => q['sentence']).toSet().length, qs.length);
    expect(qs.length, greaterThanOrEqualTo(20));
  });
  test('unit4 园地 7 字：报告 2.3 精简的 19 题已删，题量仍够', () {
    final src = jsonDecode(
            File('assets/tongbian/g3a/chinese-unit4.json').readAsStringSync())
        as Map<String, dynamic>;
    List<String> ids(String step) => ((src[step] as Map)['questions'] as List)
        .map((q) => (q as Map)['id'] as String)
        .toList();
    final sf = ids('stepSentenceFill');
    final tr = ids('stepTransfer');
    for (final id in ['sf9', 'sfw60', 'sfw62', 'sfw64', 'sfw67', 'sfw68', 'sfw69']) {
      expect(sf.contains(id), isFalse, reason: id);
    }
    for (final id in [
      'tr27', 'tr28', 'tr29', 'tr30', 'tr31', 'tr32', //
      'tr33', 'tr34', 'tr35', 'tr37', 'tr39', 'tr40',
    ]) {
      expect(tr.contains(id), isFalse, reason: id);
    }
    expect(sf.length, greaterThanOrEqualTo(100));
    expect(tr.length, greaterThanOrEqualTo(20));
  });
}
