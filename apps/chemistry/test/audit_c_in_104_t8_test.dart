import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-104：T8 U1-X1-4 解析只写现象，不出现教材没有的「碱性」，防回归。
void main() {
  test('U1-X1-4 解析不含「碱性」，写明变红与红色消失', () {
    final text = File('assets/rj/g9a/data/chemistry_unit1_experiments.json')
        .readAsStringSync();
    final start = text.indexOf('"id": "U1-X1-4"');
    final end = text.indexOf('"id": "U1-X1-6"');
    final seg = text.substring(start, end);
    expect(seg.contains('碱性'), isFalse);
    expect(seg.contains('溶液变红'), isTrue);
    expect(seg.contains('红色消失'), isTrue);
  });
}
