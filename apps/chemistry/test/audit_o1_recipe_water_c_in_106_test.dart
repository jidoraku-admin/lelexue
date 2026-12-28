import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// C-IN-106 O1：电解水搭建（recipes.json）不写教材没有的体积比 2∶1 / 质量比 1∶8。
void main() {
  test('recipes.json 电解水搭建不含体积比、1∶8', () {
    final s = File('assets/rj/g9a/data/recipes.json').readAsStringSync();
    expect(s.contains('体积比'), isFalse);
    expect(s.contains('1∶8'), isFalse);
    expect(s.contains('2 倍'), isFalse);
  });

  test('电解水台面画布不写体积比文字', () {
    final s = File('lib/slices/recipe/recipe_water_bench.dart')
        .readAsStringSync();
    expect(s.contains('体积约 2∶1'), isFalse);
  });
}
