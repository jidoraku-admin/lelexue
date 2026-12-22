import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/experiment_models.dart';
import 'package:lelexue_chemistry/content/phenomenon_model.dart';

Map<String, PhenomenonScene> _scenes() => parsePhenomenonScenes(
  File('assets/rj/g9a/data/chemistry_phenomena.json').readAsStringSync(),
);

List<PredictionExperiment> _allPredictions() => [
  for (final u in [1, 2, 3, 4, 5, 6, 7])
    ...parseExperimentSet(
      File(
        'assets/rj/g9a/data/chemistry_unit${u}_experiments.json',
      ).readAsStringSync(),
    ).predictions,
];

void main() {
  test('全部预测题的 phenomenonKey 都有场景', () {
    final preds = _allPredictions();
    expect(preds.length, 20);
    validatePhenomenaCover(preds, _scenes());
  });

  test('缺失场景抛 FormatException', () {
    expect(
      () => validatePhenomenaCover(_allPredictions(), const {}),
      throwsFormatException,
    );
  });

  test('每个场景每幕有字幕', () {
    for (final s in _scenes().values) {
      expect(s.scenes, isNotEmpty);
      for (final f in s.scenes) {
        expect(f.caption.trim(), isNotEmpty);
      }
    }
  });

  test('非法数据抛 FormatException', () {
    for (final bad in [
      'not json',
      '{}',
      '{"scenes": {"k": []}}',
      '{"scenes": {"k": [{"caption": "", "layers": []}]}}',
      '{"scenes": {"k": [{"caption": "a", "layers": [1]}]}}',
      '{"scenes": {"k": [{"caption": "发生爆炸", "layers": []}]}}',
    ]) {
      expect(() => parsePhenomenonScenes(bad), throwsFormatException);
    }
  });
}
