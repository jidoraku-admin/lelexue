import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_unit2_level2_content.dart';
import 'package:lelexue_chemistry/content/chemistry_content.dart';
import 'unit1_fixture.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';

final _kpPattern = RegExp(r'^chemistry\.g\d+\.v\d+\.u\d+\.k\d{3}$');

const _unit2Kps = [
  'chemistry.g9.v1.u02.k001',
  'chemistry.g9.v1.u02.k002',
  'chemistry.g9.v1.u02.k003',
  'chemistry.g9.v1.u02.k004',
];

final _unit1 = loadUnit1Fixture();
final e2Questions = loadE2Fixture();

void main() {
  test('第二单元 2★ 题目结构合法', () {
    expect(u2Level2Questions, isNotEmpty);
    for (final q in u2Level2Questions) {
      expect(_kpPattern.hasMatch(q.knowledgePointId), isTrue, reason: q.id);
      expect(q.options.length, greaterThanOrEqualTo(2), reason: q.id);
      expect(
        q.answerIndex,
        inInclusiveRange(0, q.options.length - 1),
        reason: q.id,
      );
      expect(
        q.options.toSet().length,
        q.options.length,
        reason: '选项不得重复 ${q.id}',
      );
      expect(q.explanation.trim(), isNotEmpty, reason: q.id);
      expect(q.level, 2, reason: '本内容只含 2★ 应用 ${q.id}');
    }
  });

  test('第二单元 2★ 覆盖 k001 至 k004，每个知识点题数不少于最少作答数', () {
    final byKp = <String, int>{};
    for (final q in u2Level2Questions) {
      byKp[q.knowledgePointId] = (byKp[q.knowledgePointId] ?? 0) + 1;
    }
    expect(byKp.keys, unorderedEquals(_unit2Kps));
    for (final e in byKp.entries) {
      expect(
        e.value,
        greaterThanOrEqualTo(ChemistryScoring.minAttempts),
        reason: e.key,
      );
    }
  });

  test('2★ 题目 id 全局唯一（含 1★、其他 2★、3★）', () {
    final ids = [
      ...e1Questions,
      ...e2Questions,
      ...e3Questions,
      ...e4Questions,
      ..._unit1.of(unit1SetU1aL2),
      ..._unit1.of(unit1SetU1bL2),
      ...u2Level2Questions,
    ].map((q) => q.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  test('第二单元 2★ 解释按实验带安全提示', () {
    for (final q in u2Level2Questions) {
      expect(q.explanation, contains('安全提示'), reason: q.id);
    }
  });
}
