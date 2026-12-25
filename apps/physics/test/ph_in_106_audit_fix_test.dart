import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// PH-IN-106：题目核对修复防回归（题干不得带内部标记「备选——」、refr-pool 情境与光路方向一致）。
void main() {
  const dir = 'assets/pep/g8a/data';
  test('ch04/ch05 review 题干不含「备选——」', () {
    for (final f in ['ch04-review.json', 'ch05-review.json']) {
      expect(File('$dir/$f').readAsStringSync().contains('备选——'), isFalse,
          reason: f);
    }
  });
  test('refr-pool 情境为空气入水，不再讲池水变浅', () {
    final s = File('$dir/ch04-observation-refraction.json').readAsStringSync();
    expect(s.contains('池水为什么看起来变浅'), isFalse);
    expect(s.contains('一束光从空气斜射入水中'), isTrue);
  });
}
