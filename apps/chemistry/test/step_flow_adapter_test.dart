import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/lab_bench_model.dart';
import 'package:lelexue_chemistry/content/sort_loader.dart';
import 'package:lelexue_chemistry/content/step_flow_adapter.dart';

const _d = 'assets/rj/g9a/data/';

List<SortQuestion> _sorts() => [
  ...parseSortQuestions(
    File('${_d}chemistry_unit2_sort.json').readAsStringSync(),
  ),
  ...parseSortQuestions(
    File('${_d}chemistry_more_sort.json').readAsStringSync(),
  ),
];

Map<String, StepFlowSpec> _specs() => parseStepFlowSpecs(
  File('${_d}chemistry_step_flow.json').readAsStringSync(),
);

void main() {
  const ids = [
    'u01.sort.001',
    'u02.sort.001',
    'u02.sort.002',
    'u04.sort.001',
    'u04.sort.002',
    'u04.sort.003',
    'u05.sort.001',
    'u06.sort.001',
    'u06.sort.002',
    'u07.sort.001',
  ];

  test('10 题全部有 spec 且步数一致，知识点与原排序题一致', () {
    final specs = _specs();
    final sorts = _sorts();
    for (final id in ids) {
      final q = sorts.firstWhere((s) => s.id.endsWith(id));
      final spec = specs[q.id];
      expect(spec, isNotNull, reason: id);
      expect(spec!.steps.length, q.expectedOrder.length, reason: id);
      final b = sortToLabBench(q, spec);
      expect(b.knowledgePointId, q.knowledgePointId);
      expect(b.level, q.level);
      expect(b.groupSize, q.expectedOrder.length);
    }
    expect(specs.length, 10);
  });

  test('正确顺序走完；打乱顺序每一步出 consequence', () {
    final specs = _specs();
    for (final q in _sorts().where((s) => specs.containsKey(s.id))) {
      final b = sortToLabBench(q, specs[q.id]!);
      final m = LabBenchMachine(b);
      for (var i = 0; i < b.steps.length; i++) {
        final other = b.steps[(i + 1) % b.steps.length];
        final bad = m.tryStep(other.apparatus, other.action);
        expect(bad.ok, isFalse, reason: q.id);
        expect(bad.hint, specs[q.id]!.steps[i].consequence);
        expect(bad.hint, isNotEmpty);
        expect(m.tryStep(b.steps[i].apparatus, b.steps[i].action).ok, isTrue);
      }
      expect(m.finished, isTrue, reason: q.id);
    }
  });

  test('consequence 与 state 无危险操作细节、无剂量', () {
    final dose = RegExp(r'\d\s*(mL|ml|g|克|毫升)');
    final danger = RegExp(r'爆炸|炸裂|烧伤|中毒|直接用手|徒手');
    for (final s in _specs().values) {
      for (final st in s.steps) {
        for (final t in [st.consequence, st.state]) {
          expect(dose.hasMatch(t), isFalse, reason: t);
          expect(danger.hasMatch(t), isFalse, reason: t);
        }
      }
    }
  });

  test('非法数据抛 FormatException', () {
    expect(() => parseStepFlowSpecs('{'), throwsFormatException);
    expect(() => parseStepFlowSpecs('{}'), throwsFormatException);
    expect(
      () => parseStepFlowSpecs('{"specs":{"a":{"steps":[]}}}'),
      throwsFormatException,
    );
    expect(
      () => parseStepFlowSpecs(
        '{"specs":{"a":{"steps":[{"action":"x","state":"s","consequence":"c"},'
        '{"action":"x","state":"s","consequence":"c"}]}}}',
      ),
      throwsFormatException,
    );
  });

  test('步数不一致抛 FormatException', () {
    final q = _sorts().first;
    expect(
      () => sortToLabBench(
        q,
        const StepFlowSpec([
          StepFlowStep(action: 'a', state: 's', consequence: 'c'),
        ]),
      ),
      throwsFormatException,
    );
  });
}
