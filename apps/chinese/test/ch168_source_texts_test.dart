// CH-168：docs/source-texts 的 p11、p43、p56 摘要已按教材页更正，防止旧错误写法回流。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _read(String name) =>
    File('../../docs/source-texts/$name').readAsStringSync();

void main() {
  test('p11 摘要是含身体部位的成语，不再写叠字、对偶', () {
    final t = _read('chinese-g3a-u01-p11.md');
    expect(t, contains('身体部位'));
    expect(t, isNot(contains('如叠字、对偶')));
  });

  test('p43 识字加油站 8 字是 妥、厘，且是查字典认字', () {
    final t = _read('chinese-g3a-u03-p43.md');
    expect(t, contains('恒、圣、萌、妥、轴、阁、培、厘'));
    expect(t, contains('查字典'));
    expect(t, isNot(contains('恒、圣、萌、安')));
  });

  test('p56 多音字是 处、假、中 三组', () {
    final t = _read('chinese-g3a-u04-p56.md');
    expect(t, contains('处、假、中'));
  });
}
