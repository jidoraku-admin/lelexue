import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/recipe_data.dart';

// 二氧化碳制取的「闯」除了在实验活动3，也要在课题3（学生真正学二氧化碳制取的那一课）里找得到。
void main() {
  test('课题3 与实验活动3 都有二氧化碳制取的闯，内容相同', () {
    final rs = parseRecipes(
      File('assets/rj/g9a/data/recipes.json').readAsStringSync(),
    );
    final a = recipeIn(rs, 'u06.a3');
    final l = recipeIn(rs, 'u06.l3');
    expect(a, isNotNull);
    expect(l, isNotNull);
    expect(l!.title, a!.title);
    expect(l.steps.length, a.steps.length);
    expect(l.benchScene, 'co2');
  });
}
