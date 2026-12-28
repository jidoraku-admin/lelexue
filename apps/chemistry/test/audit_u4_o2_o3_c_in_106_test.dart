import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-106：第二轮核对 O2（肥皂水、煮沸、蒸馏降硬度）、O3（一贴二低三靠口诀）防回归。
void main() {
  final s = File('assets/rj/g9a/data/chemistry_pour_sort.json')
      .readAsStringSync();

  test('O2：硬水软水倒水分类不再出现肥皂水、煮沸、蒸馏降硬度', () {
    for (final w in ['肥皂水', '生活中把水煮沸', '实验室里蒸馏', '降低水的硬度']) {
      expect(s.contains(w), isFalse, reason: w);
    }
  });

  test('O3：过滤分类不再用教材没有的口诀名', () {
    for (final w in [
      '一贴二低三靠',
      '"name": "一贴"',
      '"name": "二低"',
      '"name": "三靠"',
    ]) {
      expect(s.contains(w), isFalse, reason: w);
    }
  });
}
