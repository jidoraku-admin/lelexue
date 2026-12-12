import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/unit7_experiment_loader.dart';

void main() {
  final set = parseUnit7Experiments(
    File(unit7ExperimentsAssetPath).readAsStringSync(),
  );

  test('第 7 单元现象预测：安全提示非空，无配方剂量', () {
    expect(set.predictions.length, 1);
    final dosage = RegExp(r'\d\s*(mL|ml|g|克|毫升)');
    for (final p in set.predictions) {
      expect(p.unit, 'U7');
      expect(p.needsSafetyGate, isTrue);
      expect(dosage.hasMatch(p.setup + p.explain), isFalse);
    }
  });

  test('第 7 单元变量控制：只改变一个因素才合格', () {
    expect(set.variableControls.length, 2);
    for (final v in set.variableControls) {
      expect(v.judge({v.varied}), isNull);
      expect(v.judge(<String>{}), isNotNull);
      expect(v.judge(v.factors.toSet()), contains('同时改变'));
    }
  });
}
