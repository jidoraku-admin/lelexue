import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-106：第二轮核对 T15b、O15b 防回归。
void main() {
  String read(String f) => File('assets/rj/g9a/data/$f').readAsStringSync();

  test('T15b：教材无「工业的血液」说法', () {
    expect(read('chemistry_fragment_words.json'), isNot(contains('工业的血液')));
  });

  test('T15b：三合一消除化石燃料组无「工业的血液/粮食」', () {
    final s = read('chemistry_triple_match.json');
    expect(s, isNot(contains('工业的血液')));
    expect(s, isNot(contains('工业的粮食')));
  });

  test('O15b：第六单元不出现乙醇（第七单元才教），换成碳酸', () {
    // C-IN-191：ps-u06-k001-b 与迁移关同三瓶，已并掉，只留 ps4-u06-k001-l3。
    final s = read('chemistry_pour_sort_u4_7.json');
    final i = s.indexOf('"id": "ps4-u06-k001-l3"');
    expect(i, greaterThanOrEqualTo(0));
    final j = s.indexOf('"id": "ps4-', i + 10);
    final seg = s.substring(i, j < 0 ? s.length : j);
    expect(seg, isNot(contains('乙醇')));
    expect(seg, contains('碳酸'));
  });
}
