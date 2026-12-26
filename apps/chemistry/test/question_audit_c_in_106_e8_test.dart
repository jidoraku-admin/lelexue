import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// C-IN-106 E8：ps-u02-k007-b「密度比空气略大」解析不再引向上排空气法（第六单元内容）。
void main() {
  test('E8 ps-u02-k007-b：解析只讲物理性质', () {
    final s = File('assets/rj/g9a/data/chemistry_pour_sort.json')
        .readAsStringSync();
    expect(s, isNot(contains('是物理性质，所以可以用向上排空气法收集')));
    expect(s, contains('密度不需要化学变化就能测出，是物理性质。'));
  });
}
