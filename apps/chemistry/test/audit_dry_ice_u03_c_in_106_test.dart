import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-106：干冰首见第六单元（P138），第 3 单元迁移关不得出现。
void main() {
  test('第 3 单元倒水分类迁移关不含「干冰」', () {
    final s = File('assets/rj/g9a/data/chemistry_pour_sort_u1_3_u03.json')
        .readAsStringSync();
    expect(s.contains('干冰'), isFalse);
    expect(s.contains('呼吸用的氧气'), isTrue);
    expect(s.contains('冰融化成水'), isTrue);
  });
}
