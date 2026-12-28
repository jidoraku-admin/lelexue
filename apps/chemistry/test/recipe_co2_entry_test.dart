import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/recipe_data.dart';

// 第二单元的「闯」除了在实验活动里，也要在课本讲这个实验的课题里找得到，
// 两处进的是同一个配方，进度共用一份。第四、六、七单元只放在实验活动里
// （重玩实测：同一关在课题与活动各占一个入口，算作重复）。
void main() {
  test('课题里的入口与实验活动是同一个配方', () {
    final rs = parseRecipes(
      File('assets/rj/g9a/data/recipes.json').readAsStringSync(),
    );
    const pairs = {'u02.l3': 'u02.a1'};
    for (final l in ['u04.l2', 'u06.l3', 'u07.l1']) {
      expect(recipeIn(rs, l), isNull, reason: '$l 不再重复放同一关');
    }
    pairs.forEach((lesson, activity) {
      final r = recipeIn(rs, lesson);
      expect(r, isNotNull, reason: lesson);
      expect(r!.lessonShortId, activity, reason: '进度记在实验活动名下');
      expect(identical(r, recipeIn(rs, activity)), isTrue);
    });
    expect(
      rs.map((r) => r.lessonShortId).toSet().length,
      rs.length,
      reason: '没有复制出第二份配方',
    );
  });

  test('alsoLessons 与别的配方重复会被拒绝', () {
    expect(
      () => parseRecipes(
        File('assets/rj/g9a/data/recipes.json')
            .readAsStringSync()
            .replaceFirst('"u02.l3"', '"u01.l1"'),
      ),
      throwsFormatException,
    );
  });
}
