import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-104：T12 fw-u03-k003 第三单元教材没有 NaCl 化学式，防回归。
void main() {
  test('fw-u03-k003 不出现 NaCl，目标含氯离子', () {
    final text = File('assets/rj/g9a/data/chemistry_fragment_words.json')
        .readAsStringSync();
    final start = text.indexOf('"id": "fw-u03-k003"');
    final end = text.indexOf('"id": "fw-u04-k007"');
    final seg = text.substring(start, end);
    expect(seg.contains('NaCl'), isFalse);
    expect(seg.contains('氯离子'), isTrue);
    expect(seg.contains('"cl-ion"'), isTrue);
  });
}
