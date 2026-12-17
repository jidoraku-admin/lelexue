import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/choice_level.dart';

// 第六章概念关数据（决定 0024：题目走数据文件，不写 Dart 常量）。
void main() {
  const loader = ChoiceLevelLoader();

  test('第六章概念关数据：7 题，第 1 节 4 题、第 2 节 3 题，判题只认正确选项', () {
    final level = loader.parseLevel(
      File('assets/pep/g8a/data/ch06-mass-density.json').readAsStringSync(),
    );
    expect(level.id, 'ch06-mass-density');
    expect(level.questions.length, 7);
    for (final q in level.questions) {
      for (var i = 0; i < q.options.length; i++) {
        expect(q.judge(i), i == q.correctIndex, reason: q.prompt);
      }
    }
  });

  test('第六章概念关已登记在 levels.json', () {
    final index = loader.parseIndex(
      File('assets/pep/g8a/data/levels.json').readAsStringSync(),
    );
    expect(index.any((e) => e.id == 'ch06-mass-density'), isTrue);
  });
}
