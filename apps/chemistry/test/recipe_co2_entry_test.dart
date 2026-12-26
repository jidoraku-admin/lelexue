import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/recipe_data.dart';

// 四个真实验的「闯」除了在实验活动里，也要在课本讲这个实验的课题里找得到，
// 两处进的是同一个配方，进度共用一份。
void main() {
  test('课题里的入口与实验活动是同一个配方', () {
    final rs = parseRecipes(
      File('assets/rj/g9a/data/recipes.json').readAsStringSync(),
    );
    const pairs = {
      'u02.l3': 'u02.a1',
      'u04.l2': 'u04.a2',
      'u06.l3': 'u06.a3',
      'u07.l1': 'u07.a4',
    };
    pairs.forEach((lesson, activity) {
      final r = recipeIn(rs, lesson);
      expect(r, isNotNull, reason: lesson);
      expect(r!.lessonShortId, activity, reason: '进度记在实验活动名下');
      expect(identical(r, recipeIn(rs, activity)), isTrue);
    });
    expect(rs.length, 6, reason: '没有复制出第二份配方');
  });

  test('alsoLessons 与别的配方重复会被拒绝', () {
    expect(
      () => parseRecipes(
        File('assets/rj/g9a/data/recipes.json')
            .readAsStringSync()
            .replaceFirst('"u06.l3"', '"u02.l3"'),
      ),
      throwsFormatException,
    );
  });
}
