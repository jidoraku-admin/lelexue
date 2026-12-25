import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-166：审计报告 2.6 的 unit7/unit8 近似重复题已删，且各组题量仍够。
void main() {
  Map<String, dynamic> load(int u) => jsonDecode(
          File('assets/tongbian/g3a/chinese-unit$u.json').readAsStringSync())
      as Map<String, dynamic>;
  Set<String> ids(Map<String, dynamic> d, String sec) =>
      ((d[sec] as Map)['questions'] as List)
          .map((q) => (q as Map)['id'] as String)
          .toSet();

  test('unit7 sfx2/tr44、unit8 sfx25 已删', () {
    final u7 = load(7), u8 = load(8);
    expect(ids(u7, 'stepSentenceFill').contains('sfx2'), isFalse);
    expect(ids(u7, 'stepTransfer').contains('tr44'), isFalse);
    expect(ids(u8, 'stepSentenceFill').contains('sfx25'), isFalse);
    expect(ids(u7, 'stepSentenceFill').length, greaterThanOrEqualTo(20));
    expect(ids(u7, 'stepTransfer').length, greaterThanOrEqualTo(20));
    expect(ids(u8, 'stepSentenceFill').length, greaterThanOrEqualTo(20));
  });
}
