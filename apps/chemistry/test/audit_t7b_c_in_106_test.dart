import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-106：第二轮核对 T7b 防回归（教材 P89 无冷凝水通入与先后）。
void main() {
  test('T7b：蒸馏排序与步骤流不含冷凝水步骤', () {
    for (final f in ['chemistry_unit2_sort.json', 'chemistry_step_flow.json']) {
      expect(
        File('assets/rj/g9a/data/$f').readAsStringSync(),
        isNot(contains('冷凝水')),
        reason: f,
      );
    }
  });
}
