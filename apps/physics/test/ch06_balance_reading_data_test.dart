import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/choice_level.dart';

// PH-601 仪器关「天平读数」数据（决定 0024：题目走数据文件）。已于 PH-6L 登记 levels.json。
void main() {
  const loader = ChoiceLevelLoader();
  final raw = File('assets/pep/g8a/data/ch06-balance-reading.json').readAsStringSync();

  test('天平读数数据：7 题，4 个互不相同选项，判题只认正确项', () {
    final level = loader.parseLevel(raw);
    expect(level.id, 'ch06-balance-reading');
    expect(level.questions.length, 7);
    for (final q in level.questions) {
      expect(q.options.toSet().length, 4, reason: q.prompt);
      for (var i = 0; i < q.options.length; i++) {
        expect(q.judge(i), i == q.correctIndex, reason: q.prompt);
      }
    }
  });

  test('读数题：砝码总质量加游码示数', () {
    final level = loader.parseLevel(raw);
    String right(int i) =>
        level.questions[i].options[level.questions[i].correctIndex];
    expect(right(0), '77.4 g'); // 50 + 20 + 5 + 2.4
    expect(right(1), '133.2 g'); // 100 + 20 + 10 + 3.2
    expect(right(2), '61.6 g'); // 50 + 10 + 1.6
    expect(right(3), '2.6 g'); // 2 + 3 × 0.2
  });

  test('天平读数已登记 levels.json（PH-6L）', () {
    final index = loader.parseIndex(
      File('assets/pep/g8a/data/levels.json').readAsStringSync(),
    );
    expect(index.any((e) => e.id == 'ch06-balance-reading'), isTrue);
  });
}
