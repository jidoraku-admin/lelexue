import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/exam.dart';

// 英语考试数据（EN-T-760 数据部分）：spec 合法、题目知识点都在 spec 内且属于所在单元、
// 每个知识点至少 2 题、核心点按服务端编码（kp-idmap）。
void main() {
  const dir = 'assets/data/exam';
  final spec = parseExamSpec(File('$dir/english-pep-g3a-exam-spec.json').readAsStringSync());
  final items = <Map<String, dynamic>>[
    for (var u = 1; u <= 6; u++)
      ...(jsonDecode(File('$dir/en-pep-g3a-unit0$u-exam-items.json').readAsStringSync())['items'] as List)
          .cast<Map<String, dynamic>>(),
  ];

  test('spec：Unit 1–6，期中 Unit 1–3，点号是服务端编码，类别齐全', () {
    expect(spec.units.map((u) => u.unitId), ['u01', 'u02', 'u03', 'u04', 'u05', 'u06']);
    expect(spec.midtermUnitIds, ['u01', 'u02', 'u03']);
    final ids = [for (final u in spec.units) for (final p in u.points) p.kpId];
    expect(ids.every((k) => RegExp(r'^english\.g3\.v1\.u0\d\.k\d{3}$').hasMatch(k)), isTrue);
    expect(ids.toSet().length, ids.length);
    expect(spec.units.expand((u) => u.points).any((p) => p.kpClass == ExamKpClass.a), isTrue);
  });

  test('题目：知识点在 spec 内且属于所在单元、题号唯一、每点至少 2 题、答案下标在选项内', () {
    final unitOf = {for (final u in spec.units) for (final p in u.points) p.kpId: u.unitId};
    final count = <String, int>{};
    for (final it in items) {
      final unit = it['unit'] as String;
      for (final k in (it['knowledgePoints'] as List).cast<String>()) {
        expect(unitOf[k], unit, reason: '${it['id']} → $k');
        count[k] = (count[k] ?? 0) + 1;
      }
      final opts = it['options'] as List;
      final idx = (it['answer'] as Map)['index'] as int;
      expect(idx >= 0 && idx < opts.length, isTrue, reason: it['id'] as String);
    }
    expect({for (final i in items) i['id']}.length, items.length);
    for (final k in unitOf.keys) {
      expect(count[k] ?? 0, greaterThanOrEqualTo(2), reason: k);
    }
  });

  test('用共通组卷：Unit 1 单元测试题量不超上限且核心点全覆盖；期中、期末能组出整卷', () {
    final bank = [
      for (final it in items)
        ExamQuestion(
          id: it['id'] as String,
          kpId: (it['knowledgePoints'] as List).first as String,
          extraKpIds: [...(it['knowledgePoints'] as List).skip(1).cast<String>()],
          unitId: it['unit'] as String,
          kind: 'choice',
          prompt: (it['stem'] as Map)['text'] as String,
          options: [for (final o in it['options'] as List) (o as Map)['text'] as String],
          answers: ['${((it['answer'] as Map)['index'] as int)}'],
        ),
    ];
    final report = validateBank(spec, bank);
    expect(report.errors, isEmpty);
    final p = composeExam(spec: spec, scope: ExamScope.unit('u01'), bank: bank, seed: 1);
    expect(p.questions.length, lessThanOrEqualTo(spec.defaults.unitCount));
    final tested = {for (final q in p.questions) ...q.kpIds};
    for (final pt in spec.unit('u01')!.points.where((x) => x.kpClass == ExamKpClass.a)) {
      expect(tested, contains(pt.kpId));
    }
    expect(composeExam(spec: spec, scope: const ExamScope.midterm(), bank: bank, seed: 1).questions.length, 30);
    expect(composeExam(spec: spec, scope: const ExamScope.final_(), bank: bank, seed: 1).questions.length, 40);
  });
}
