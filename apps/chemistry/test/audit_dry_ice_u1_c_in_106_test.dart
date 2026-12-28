import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-106：第二轮核对 B3 防回归（干冰首见第六单元，第一单元题不得出现）。
void main() {
  test('第一单元落物关不含干冰', () {
    final s = File('assets/rj/g9a/data/unit1_drop.json').readAsStringSync();
    expect(s, isNot(contains('干冰')));
  });

  test('第一单元物理/化学变化分类篮不含干冰', () {
    final s = File('assets/rj/g9a/data/chemistry_basket.json')
        .readAsStringSync();
    final start = s.indexOf('basket-u01-change');
    expect(start, greaterThanOrEqualTo(0));
    final end = s.indexOf('basket-u02', start);
    final seg = s.substring(start, end < 0 ? s.length : end);
    expect(seg, isNot(contains('干冰')));
  });
}
