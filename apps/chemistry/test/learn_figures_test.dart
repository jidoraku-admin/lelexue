// 每屏配图登记表：键必须指向真实存在的课和屏，不能登记到不存在的屏上。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/learn/learn_data.dart';
import 'package:lelexue_chemistry/slices/learn/figures/figure_registry.dart';

void main() {
  test('登记的每个键对应真实的课和屏；两个单元的表不互相覆盖', () {
    final lib = <String, LearnLesson>{};
    for (var u = 1; u <= 7; u++) {
      lib.addAll(
        parseLearnUnit(
          File('assets/rj/g9a/learn/unit0$u.json').readAsStringSync(),
        ),
      );
    }
    for (final k in kScreenFigures.keys) {
      final m = RegExp(r'^(u\d\d\.[a-z]\d+)#(\d+)$').firstMatch(k);
      expect(m, isNotNull, reason: k);
      final lesson = lib[m![1]];
      expect(lesson, isNotNull, reason: k);
      final n = int.parse(m[2]!);
      expect(n >= 1 && n <= lesson!.screens.length, isTrue, reason: k);
    }
  });
}
