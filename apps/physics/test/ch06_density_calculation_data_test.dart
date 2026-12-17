import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/choice_level.dart';

// 第六章计算关「密度计算与 m-V 图像」数据（PH-602，决定 0024）。已于 PH-6L 登记 levels.json。
void main() {
  const loader = ChoiceLevelLoader();
  late ChoiceLevel level;

  setUpAll(() {
    level = loader.parseLevel(
      File('assets/pep/g8a/data/ch06-density-calculation.json').readAsStringSync(),
    );
  });

  test('2★ 判定：不少于 5 题，每题 4 个互不相同选项，判题只认正确项', () {
    expect(level.id, 'ch06-density-calculation');
    expect(level.questions.length, greaterThanOrEqualTo(5));
    for (final q in level.questions) {
      expect(q.options.length, 4, reason: q.prompt);
      expect(q.options.toSet().length, q.options.length, reason: q.prompt);
      for (var i = 0; i < q.options.length; i++) {
        expect(q.judge(i), i == q.correctIndex, reason: q.prompt);
      }
    }
  });

  test('已登记 levels.json（PH-6L）', () {
    final index = loader.parseIndex(
      File('assets/pep/g8a/data/levels.json').readAsStringSync(),
    );
    expect(index.any((e) => e.id == 'ch06-density-calculation'), isTrue);
  });
}
