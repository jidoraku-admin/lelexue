import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/unit4_experiment_loader.dart';

void main() {
  test('第 4 单元实验数据可解析，安全提示非空，找错至少一处错误', () {
    final set = parseUnit4Experiments(
      File(unit4ExperimentsAssetPath).readAsStringSync(),
    );
    expect(set.predictions.length, 2);
    expect(set.spotErrors.length, 1);
    for (final p in set.predictions) {
      expect(p.unit, 'U4');
      expect(p.needsSafetyGate, isTrue);
      expect(p.options.length, greaterThanOrEqualTo(2));
    }
    final s = set.spotErrors.single;
    expect(s.errorCount, 3);
    expect(s.hotspots.any((h) => !h.isError), isTrue);
  });
}
