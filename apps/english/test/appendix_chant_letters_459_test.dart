import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // EN-T-459 第二轮 11b：附录 2（p82）U5 歌谣 Qq–Uu，U6 歌谣 Vv–Zz。
  test('EN-T-459：u5-chant 含 u，u6-chant 不含 u', () {
    final d = jsonDecode(
      File('assets/learn/pep/appendix.json').readAsStringSync(),
    );
    final chants = (d['appendix2'] as List).cast<Map>();
    final u5 = chants.firstWhere((e) => e['chantId'] == 'u5-chant');
    final u6 = chants.firstWhere((e) => e['chantId'] == 'u6-chant');
    expect(u5['letters'], ['q', 'r', 's', 't', 'u']);
    expect(u5['exampleWords'], contains('up'));
    expect(u6['letters'], ['v', 'w', 'x', 'y', 'z']);
    expect(u6['exampleWords'], isNot(contains('up')));
    expect(u6['title'], isNot(contains('Uu')));
  });
}
