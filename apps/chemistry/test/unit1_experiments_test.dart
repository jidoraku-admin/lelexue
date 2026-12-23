import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/unit1_experiment_loader.dart';

void main() {
  test('第一单元实验 1-3、1-4、1-6 与 P21 蜡烛预测数据可解析，source 填教材编号，无剂量', () {
    final set = parseUnit1Experiments(
      File(unit1ExperimentsAssetPath).readAsStringSync(),
    );
    expect(set.predictions.length, 4);
    final dosage = RegExp(r'\d\s*(mL|ml|g|克|毫升)');
    for (final p in set.predictions) {
      expect(p.unit, 'U1');
      expect(p.needsSafetyGate, isTrue);
      expect(p.options.length, greaterThanOrEqualTo(2));
      expect(p.source, contains('人教版'));
      expect(dosage.hasMatch(p.setup + p.explain), isFalse);
    }
  });
}
