import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/exam.dart';

// chemistry考试数据：spec 合法、点号是服务端编码（kp-idmap）、题目知识点属于所在单元、每点至少 2 题、
// 能用共通组卷整场（单元、期中、期末）。
void main() {
  const dir = 'assets/rj/exam';
  final spec = parseExamSpec(File('$dir/chemistry-g9a-exam-spec.json').readAsStringSync());
  final items = <Map<String, dynamic>>[
    for (final f in [
    '$dir/chemistry-g9a-u01-exam-items.json',
    '$dir/chemistry-g9a-u02-exam-items.json',
    '$dir/chemistry-g9a-u03-exam-items.json',
    '$dir/chemistry-g9a-u04-exam-items.json',
    '$dir/chemistry-g9a-u05-exam-items.json',
    '$dir/chemistry-g9a-u06-exam-items.json',
    '$dir/chemistry-g9a-u07-exam-items.json',
    ])
      ...(jsonDecode(File(f).readAsStringSync())['items'] as List).cast<Map<String, dynamic>>(),
  ];

  test('spec：单元齐全，点号是服务端编码且不重复，有核心点', () {
    expect(spec.units.map((u) => u.unitId), ['u01', 'u02', 'u03', 'u04', 'u05', 'u06', 'u07']);
    final ids = [for (final u in spec.units) for (final p in u.points) p.kpId];
    expect(ids.every((k) => RegExp(r'^chemistry\.g9\.v1\.u0\d\.k\d{3}$').hasMatch(k)), isTrue);
    expect(ids.toSet().length, ids.length);
    expect(spec.units.expand((u) => u.points).any((p) => p.kpClass == ExamKpClass.a), isTrue);
  });

  test('题目：知识点在 spec 内、题号唯一、每点至少 2 题、答案下标在选项内', () {
    final known = {for (final u in spec.units) for (final p in u.points) p.kpId};
    final count = <String, int>{};
    for (final it in items) {
      for (final k in (it['knowledgePoints'] as List).cast<String>()) {
        expect(known, contains(k), reason: '${it['id']} → $k');
        count[k] = (count[k] ?? 0) + 1;
      }
      final opts = it['options'] as List;
      final idx = (it['answer'] as Map)['index'] as int;
      expect(idx >= 0 && idx < opts.length, isTrue, reason: it['id'] as String);
    }
    expect({for (final i in items) i['id']}.length, items.length);
    for (final k in known) {
      expect(count[k] ?? 0, greaterThanOrEqualTo(2), reason: k);
    }
  });

  test('用共通组卷：单元题量不超上限且核心点全覆盖；期中、期末能组出整卷', () {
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
    expect(validateBank(spec, bank).errors, isEmpty);
    for (final u in spec.units) {
      final p = composeExam(spec: spec, scope: ExamScope.unit(u.unitId), bank: bank, seed: 1);
      expect(p.questions.length, lessThanOrEqualTo(spec.defaults.unitCount));
      final tested = {for (final q in p.questions) ...q.kpIds};
      final part = p.partCount == 1;
      if (part) {
        for (final pt in u.points.where((x) => x.kpClass == ExamKpClass.a)) {
          expect(tested, contains(pt.kpId), reason: u.unitId);
        }
      }
    }
    expect(composeExam(spec: spec, scope: const ExamScope.midterm(), bank: bank, seed: 1).questions, isNotEmpty);
    expect(composeExam(spec: spec, scope: const ExamScope.final_(), bank: bank, seed: 1).questions, isNotEmpty);
  });
}
