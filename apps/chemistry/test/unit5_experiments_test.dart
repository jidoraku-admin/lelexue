import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/unit5_experiment_loader.dart';

void main() {
  test('第 5 单元实验 5-1、5-2 预测数据可解析，source 填教材编号，无剂量', () {
    final set = parseUnit5Experiments(
      File(unit5ExperimentsAssetPath).readAsStringSync(),
    );
    expect(set.predictions.length, 3);
    final dosage = RegExp(r'\d\s*(mL|ml|g|克|毫升)');
    for (final p in set.predictions) {
      expect(p.unit, 'U5');
      expect(p.needsSafetyGate, isTrue);
      expect(p.options.length, greaterThanOrEqualTo(2));
      expect(p.source, contains('人教版九年级上册'));
      expect(dosage.hasMatch(p.setup + p.explain), isFalse);
    }
  });
}
