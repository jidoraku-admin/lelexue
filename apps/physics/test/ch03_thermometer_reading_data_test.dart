import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/choice_level.dart';

// PH-302 仪器关「温度计读数」数据（决定 0024：题目走数据文件）。上线前不登记 levels.json。
void main() {
  const loader = ChoiceLevelLoader();
  final raw =
      File('assets/pep/g8a/data/ch03-thermometer-reading.json').readAsStringSync();

  test('温度计读数数据：7 题，4 个互不相同选项，判题只认正确项', () {
    final level = loader.parseLevel(raw);
    expect(level.id, 'ch03-thermometer-reading');
    expect(level.questions.length, 7);
    for (final q in level.questions) {
      expect(q.options.toSet().length, 4, reason: q.prompt);
      for (var i = 0; i < q.options.length; i++) {
        expect(q.judge(i), i == q.correctIndex, reason: q.prompt);
      }
    }
  });

  test('读数题：按分度值与零刻度线上下方判读', () {
    final level = loader.parseLevel(raw);
    String right(int i) =>
        level.questions[i].options[level.questions[i].correctIndex];
    expect(right(0), '26 ℃'); // 20 + 6 × 1
    expect(right(1), '36 ℃'); // 30 + 3 × 2
    expect(right(2), '1 ℃'); // 10 ÷ 10
    expect(right(3), '-4 ℃'); // 零下 4 格
    expect(right(4), '37.5 ℃'); // 37 + 5 × 0.1
  });

  test('温度计读数已登记 levels.json（PH-3L）', () {
    final index = loader.parseIndex(
      File('assets/pep/g8a/data/levels.json').readAsStringSync(),
    );
    expect(index.any((e) => e.id == 'ch03-thermometer-reading'), isTrue);
  });
}
