// MA-136：T7b 学页不再讲「旧时 1 斤 = 16 两」（课本 p38 没有，resolution-math.md）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final f in ['unit03.json', 'explain_manifest.json']) {
    test('$f 不含旧时 16 两', () {
      final s = File('assets/pep/g3a/learn/$f').readAsStringSync();
      expect(s, isNot(contains('16 两')));
      expect(s, contains('现在 1 斤 = 10 两'));
    });
  }
}
