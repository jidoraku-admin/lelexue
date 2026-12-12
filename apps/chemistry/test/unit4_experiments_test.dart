import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/unit4_experiment_loader.dart';

void main() {
  test('第 4 单元实验数据可解析，安全提示非空，无配方剂量', () {
    final set = parseUnit4Experiments(
      File(unit4ExperimentsAssetPath).readAsStringSync(),
    );
    expect(set.predictions.length, 2);
    expect(set.spotErrors.length, 1);
    expect(set.matches.length, 1);
    final m = set.matches.single;
    expect(m.judge([0, 1, 2]), isTrue);
    expect(m.judge([1, 0, 2]), isFalse);
    final dosage = RegExp(r'\d\s*(mL|ml|g|克|毫升)');
    for (final p in set.predictions) {
      expect(p.unit, 'U4');
      expect(p.needsSafetyGate, isTrue);
      expect(dosage.hasMatch(p.setup + p.explain), isFalse);
    }
    expect(set.spotErrors.first.errorCount, 3);
  });
}
