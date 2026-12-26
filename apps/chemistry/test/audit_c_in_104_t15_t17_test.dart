import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-104：第二轮结论 T15、T17 防回归（排水法无“大气泡”判据；第一单元无铜丝灼烧/氧化铜）。
void main() {
  String read(String n) => File('assets/rj/g9a/data/$n').readAsStringSync();

  test('T15：e1-q8 与 recipes 不再用“大气泡”作集满判据', () {
    expect(read('chemistry_unit2_e1_questions.json').contains('大气泡'), isFalse);
    expect(read('recipes.json').contains('大气泡'), isFalse);
    expect(
      read('chemistry_unit2_e1_questions.json').contains('集气瓶里的水被排完以后'),
      isTrue,
    );
  });

  test('T17：u1a-l3-q3 不含铜丝灼烧与氧化铜', () {
    final s = read('chemistry_unit1_questions.json');
    expect(s.contains('铜丝'), isFalse);
    expect(s.contains('氧化铜'), isFalse);
    expect(s.contains('铜绿'), isTrue);
  });
}
