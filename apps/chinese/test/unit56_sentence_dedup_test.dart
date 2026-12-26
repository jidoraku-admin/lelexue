import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-166：unit5/6 句中选词近重复题（审计报告 2.6）已删，题量仍够。
void main() {
  Set<String> sfIds(int u, int minCount) {
    final src = jsonDecode(File('assets/tongbian/g3a/chinese-unit$u.json')
        .readAsStringSync()) as Map<String, dynamic>;
    final qs = ((src['stepSentenceFill'] as Map)['questions'] as List);
    expect(qs.length, greaterThanOrEqualTo(minCount));
    return qs.map((q) => (q as Map)['id'] as String).toSet();
  }

  test('unit5 近重复 sfw112/sfw114 已删', () {
    final ids = sfIds(5, 50);
    for (final id in ['sfw112', 'sfw114']) {
      expect(ids.contains(id), isFalse, reason: id);
    }
  });
  test('unit6 近重复 sfw120/sfw159/sfw188 已删', () {
    final ids = sfIds(6, 100);
    for (final id in ['sfw120', 'sfw159', 'sfw188']) {
      expect(ids.contains(id), isFalse, reason: id);
    }
  });
}
