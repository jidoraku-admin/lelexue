import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/experiment_models.dart';
import 'package:lelexue_chemistry/content/unit7_experiment_loader.dart';

void main() {
  test('选择题（choices）可解析并判分', () {
    const raw = '''
{"choices":[{"id":"U6-X6-2-c","unit":"U6","question":"怎样检验二氧化碳？",
"options":["通入澄清石灰水，看是否变浑浊","闻气味"],"answer":0,
"explain":"二氧化碳使澄清石灰水变浑浊。","source":"人教版九年级上册"}]}
''';
    final set = parseExperimentSet(raw);
    expect(set.choices.length, 1);
    final c = set.choices.first;
    final right = c.options.indexOf('通入澄清石灰水，看是否变浑浊');
    expect(c.isCorrect(right), isTrue);
    expect(c.isCorrect(1 - right), isFalse);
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
