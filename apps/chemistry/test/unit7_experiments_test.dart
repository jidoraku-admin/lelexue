import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/unit7_experiment_loader.dart';

void main() {
  test('第 7 单元实验数据可解析，安全提示非空，无配方剂量', () {
    final set = parseUnit7Experiments(
      File(unit7ExperimentsAssetPath).readAsStringSync(),
    );
    expect(set.predictions.length, 1);
    expect(set.variableControls.length, 2);
    final dosage = RegExp(r'\d\s*(mL|ml|g|克|毫升)');
    for (final p in set.predictions) {
      expect(p.unit, 'U7');
      expect(p.needsSafetyGate, isTrue);
      expect(dosage.hasMatch(p.setup + p.explain), isFalse);
    }
    for (final v in set.variableControls) {
      expect(v.safety.isNotEmpty, isTrue);
      expect(v.judge({v.varied}), isNull);
      expect(v.judge(v.factors.toSet()), contains('同时改变'));
      expect(v.judge(<String>{}), isNotNull);
    }
  });
}
