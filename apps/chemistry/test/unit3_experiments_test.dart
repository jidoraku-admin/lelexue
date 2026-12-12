import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/unit3_experiment_loader.dart';

void main() {
  test('第 3 单元实验数据可解析，安全提示非空，无配方剂量', () {
    final set = parseUnit3Experiments(
      File(unit3ExperimentsAssetPath).readAsStringSync(),
    );
    expect(set.predictions.length, 2);
    final dosage = RegExp(r'\d\s*(mL|ml|g|克|毫升)');
    for (final p in set.predictions) {
      expect(p.unit, 'U3');
      expect(p.needsSafetyGate, isTrue);
      expect(p.options.length, greaterThanOrEqualTo(2));
      expect(dosage.hasMatch(p.setup + p.explain), isFalse);
    }
  });
}
