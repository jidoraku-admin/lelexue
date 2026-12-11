import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/question.dart';
import 'package:lelexue_chemistry/content/chemistry_content.dart';

import 'unit1_fixture.dart';

import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:shared/core/core.dart';

final _userId = UserId('u-test-2');

final _kpPattern = RegExp(r'^chemistry\.g\d+\.v\d+\.u\d+\.k\d{3}$');

const _unit2Kps = [
  'chemistry.g9.v1.u02.k001',
  'chemistry.g9.v1.u02.k002',
  'chemistry.g9.v1.u02.k003',
  'chemistry.g9.v1.u02.k004',
];

final _unit1 = loadUnit1Fixture();
final e2Questions = loadE2Fixture();
final u2Level2Questions = loadUnitFixture(2).of(unit2SetL2);

/// 第二单元 3★ 题目来自数据文件（C2-06，0024），四个题组按知识点划分。
final _unit2 = parseUnitQuestions(
  File(unitQuestionsAssetPath(2)).readAsStringSync(),
);

final List<Question> u2Level3Questions = [
  for (final k in ['U2-K1-L3', 'U2-K2-L3', 'U2-K3-L3', 'U2-K4-L3'])
    ..._unit2.of(k),
];

void main() {
  test('第二单元 3★ 题目结构合法', () {
    expect(u2Level3Questions, isNotEmpty);
    for (final q in u2Level3Questions) {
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
      expect(q.level, 3, reason: '本内容只含 3★ 迁移 ${q.id}');
    }
  });

  test('第二单元 3★ 覆盖 k001 至 k004，每个知识点题数不少于最少作答数', () {
    final byKp = <String, int>{};
    for (final q in u2Level3Questions) {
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

  test('3★ 题目 id 全局唯一（含 1★、2★、3★ 各单元）', () {
    final ids = [
      ...e1Questions,
      ...e2Questions,
      ...e3Questions,
      ...e4Questions,
      ..._unit1.of(unit1SetU1aL1),
      ..._unit1.of(unit1SetU1bL1),
      ..._unit1.of(unit1SetU1aL2),
      ..._unit1.of(unit1SetU1bL2),
      ..._unit1.of(unit1SetU1aL3),
      ..._unit1.of(unit1SetU1bL3),
      ...u2Level2Questions,
      ...u2Level3Questions,
    ].map((q) => q.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  test('3★ 题目情境与 2★ 不同（新语境）', () {
    final level2Prompts = u2Level2Questions.map((q) => q.prompt).toSet();
    for (final q in u2Level3Questions) {
      expect(level2Prompts.contains(q.prompt), isFalse, reason: q.id);
    }
  });

  test('3★ 每题解释都带对应实验的安全提示', () {
    for (final q in u2Level3Questions) {
      expect(q.explanation, contains('安全提示'), reason: q.id);
    }
  });

  test('3★ 作答计分：未配置间隔时不记录，配置后需新语境标记', () {
    final off = ChemistryScoring(userId: _userId);
    expect(
      off.recordAnswer(
        knowledgePointId: 'chemistry.g9.v1.u02.k001',
        level: 3,
        correct: true,
        answeredAt: DateTime.utc(2026, 12, 2),
        newContext: true,
      ),
      isFalse,
    );
    final on = ChemistryScoring(
      userId: _userId,
      reviewInterval: const Duration(days: 1),
    );
    expect(
      () => on.recordAnswer(
        knowledgePointId: 'chemistry.g9.v1.u02.k001',
        level: 3,
        correct: true,
        answeredAt: DateTime.utc(2026, 12, 2),
      ),
      throwsArgumentError,
    );
  });
}
