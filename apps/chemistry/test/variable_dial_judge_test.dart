import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/experiment_models.dart';
import 'package:lelexue_chemistry/content/variable_dial_judge.dart';

VariableControlExperiment _real() => parseExperimentSet(
  File('assets/rj/g9a/data/chemistry_unit7_experiments.json')
      .readAsStringSync(),
).variableControls.first;

void main() {
  test('只改目标因素：有效对照且给出预期现象', () {
    final e = _real();
    final o = evaluate(e, {e.varied: true});
    expect(o.isControlled, isTrue);
    expect(o.isTarget, isTrue);
    expect(o.result, e.expectedResult);
  });

  test('只改非目标因素：有效对照但不是目标', () {
    final e = _real();
    final other = e.factors.firstWhere((f) => f != e.varied);
    final o = evaluate(e, {other: true});
    expect(o.isControlled, isTrue);
    expect(o.isTarget, isFalse);
  });

  test('同时改两个或一个都不改：非有效对照', () {
    final e = _real();
    final two = {e.factors[0]: true, e.factors[1]: true};
    expect(evaluate(e, two).isControlled, isFalse);
    expect(evaluate(e, {}).isControlled, isFalse);
  });

  test('未知因素抛 FormatException；varied 不在 factors 抛错', () {
    final e = _real();
    expect(() => evaluate(e, {'不存在': true}), throwsFormatException);
    expect(
      () => VariableControlExperiment.fromJson({
        'id': 'x',
        'factors': ['a'],
        'varied': 'b',
        'expectedResult': 'r',
        'explain': 'e',
      }),
      throwsFormatException,
    );
  });
}
