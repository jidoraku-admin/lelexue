import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// PH-IN-106：题目核对修复防回归（题干不得带内部标记「备选——」）。
void main() {
  const dir = 'assets/pep/g8a/data';
  test('ch04/ch05 review 题干不含「备选——」', () {
    for (final f in ['ch04-review.json', 'ch05-review.json']) {
      expect(File('$dir/$f').readAsStringSync().contains('备选——'), isFalse,
          reason: f);
    }
  });
}
