import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-106：E20/T5 防回归（实验活动 4 是小木块、小煤块，不是乒乓球碎片、滤纸碎片）。
void main() {
  test('E20：ps-u07-k002 不含乒乓球/滤纸碎片，换成小木块先燃烧', () {
    final s = File('assets/rj/g9a/data/chemistry_pour_sort.json')
        .readAsStringSync();
    expect(s, isNot(contains('乒乓球')));
    expect(s, contains('同样加热，小木块先燃烧，小煤块后燃烧'));
  });
}
