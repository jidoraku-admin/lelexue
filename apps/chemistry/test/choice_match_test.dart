import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/unit6_experiment_loader.dart';
import 'package:lelexue_chemistry/content/unit7_experiment_loader.dart';

void main() {
  test('X6-2 选择题可解析并判分', () {
    final set = parseUnit6Experiments(
      File(unit6ExperimentsAssetPath).readAsStringSync(),
    );
    expect(set.choices.length, 1);
    expect(set.choices.first.isCorrect(0), isTrue);
    expect(set.choices.first.isCorrect(1), isFalse);
  });

  test('X7-2 配对可解析并判分', () {
    final set = parseUnit7Experiments(
      File(unit7ExperimentsAssetPath).readAsStringSync(),
    );
    final m = set.matches.single;
    expect(m.judge([0, 1, 2]), isTrue);
    expect(m.judge([1, 0, 2]), isFalse);
  });
}
