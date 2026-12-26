import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-106：第二轮核对 O2 防回归（教材无肥皂水区分硬水软水；P88 只写钙镁化合物、水垢、洗衣浪费肥皂）。
void main() {
  test('O2：硬水与软水迁移关不含肥皂水区分', () {
    final all = File('assets/rj/g9a/data/chemistry_pour_sort_u4_7.json')
        .readAsStringSync();
    final i = all.indexOf('"id": "ps4-u04-k004-l3"');
    final j = all.indexOf('"id": "ps4-u04-k005-l3"');
    expect(i, greaterThan(0));
    expect(j, greaterThan(i));
    final seg = all.substring(i, j);
    expect(seg, isNot(contains('肥皂水')));
    expect(seg, isNot(contains('泡沫')));
    expect(seg, isNot(contains('浮渣')));
  });
}
