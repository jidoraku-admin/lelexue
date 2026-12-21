import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/lab_bench_model.dart';

List<LabBenchQuestion> _all() => parseLabBenchQuestions(
  File('assets/rj/g9a/data/chemistry_lab_bench.json').readAsStringSync(),
);

void main() {
  test('数据：asset 可解析，id 唯一，每题步骤可走通', () {
    final qs = _all();
    expect(qs.map((q) => q.id).toSet().length, qs.length);
    for (final q in qs) {
      final m = LabBenchMachine(q);
      for (final s in q.steps.take(q.groupSize)) {
        expect(m.tryStep(s.apparatus, s.action).ok, isTrue);
      }
      expect(m.finished, isTrue);
    }
  });

  test('状态机：错误操作不前进，撤销回到上一步', () {
    final q = _all().first;
    final m = LabBenchMachine(q);
    final s0 = q.steps[0];
    final bad = m.tryStep(s0.apparatus, '吹灭');
    expect(bad.ok, isFalse);
    expect(bad.hint, s0.errorHint);
    expect(m.current, 0);
    expect(m.tryStep(s0.apparatus, s0.action).ok, isTrue);
    expect(m.current, 1);
    m.undo();
    expect(m.current, 0);
    expect(m.canUndo, isFalse);
  });

  test('状态机：非法仪器抛错', () {
    final m = LabBenchMachine(_all().first);
    expect(() => m.tryStep('不存在的仪器', '检查'), throwsArgumentError);
  });

  test('非法数据抛 FormatException', () {
    expect(() => parseLabBenchQuestions('{'), throwsFormatException);
    expect(
      () => parseLabBenchQuestions('{"questions": []}'),
      throwsFormatException,
    );
    const base =
        '{"questions":[{"id":"x","knowledgePointId":"k","title":"t",'
        '"explain":"e","apparatusList":["a"],"steps":STEPS}]}';
    expect(
      () => parseLabBenchQuestions(base.replaceFirst('STEPS', '[]')),
      throwsFormatException,
    );
    expect(
      () => parseLabBenchQuestions(
        base.replaceFirst(
          'STEPS',
          '[{"apparatus":"b","action":"x","resultState":"r","errorHint":"h"}]',
        ),
      ),
      throwsFormatException,
    );
  });
}
