import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-104：E10 判断反应类型一关用教材 P44 的高锰酸钾分解，不出现首见于第五单元的氯酸钾。
void main() {
  test('ps-u02-k008-l3 不含氯酸钾，含高锰酸钾分解', () {
    final s = File('assets/rj/g9a/data/chemistry_pour_sort_u1_3_u02.json')
        .readAsStringSync();
    final start = s.indexOf('"id": "ps-u02-k008-l3"');
    final end = s.indexOf('"id": "ps-u02-k009-l3"');
    expect(start >= 0 && end > start, isTrue);
    final seg = s.substring(start, end);
    expect(seg.contains('氯酸钾'), isFalse);
    expect(seg.contains('高锰酸钾 → 锰酸钾 + 二氧化锰 + 氧气'), isTrue);
  });
}
