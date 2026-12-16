import 'package:flutter_test/flutter_test.dart';

import 'unit1_fixture.dart';

import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:shared/core/core.dart';

final _userId = UserId('u-test-1');

final _kpPattern = RegExp(r'^chemistry\.g\d+\.v\d+\.u\d+\.k\d{3}$');

final _unit1 = loadUnit1Fixture();

void main() {
  for (final entry in {
    'U1A 3★': _unit1.of(unit1SetU1aL3),
    'U1B 3★': _unit1.of(unit1SetU1bL3),
  }.entries) {
    test('${entry.key} 题目结构合法', () {
      expect(entry.value, isNotEmpty);
      for (final q in entry.value) {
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
        expect(q.level, 3, reason: '本切片只含 3★ 迁移 ${q.id}');
      }
    });
  }

  test('3★ 题目 id 与 1★、2★ 题目均不重复', () {
    final ids = [
      ..._unit1.of(unit1SetU1aL1),
      ..._unit1.of(unit1SetU1bL1),
      ..._unit1.of(unit1SetU1aL2),
      ..._unit1.of(unit1SetU1bL2),
      ..._unit1.of(unit1SetU1aL3),
      ..._unit1.of(unit1SetU1bL3),
    ].map((q) => q.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  test('3★ 每个知识点题数不少于最少作答数', () {
    final byKp = <String, int>{};
    for (final q in [
      ..._unit1.of(unit1SetU1aL3),
      ..._unit1.of(unit1SetU1bL3),
    ]) {
      byKp[q.knowledgePointId] = (byKp[q.knowledgePointId] ?? 0) + 1;
    }
    expect(
      byKp.keys,
      containsAll(['chemistry.g9.v1.u01.k001', 'chemistry.g9.v1.u01.k002']),
    );
    for (final e in byKp.entries) {
      expect(
        e.value,
        greaterThanOrEqualTo(ChemistryScoring.minAttempts),
        reason: e.key,
      );
    }
  });

  test('U1B 3★ 每题都带加热安全提示', () {
    for (final q in _unit1.of(unit1SetU1bL3)) {
      expect(q.explanation, contains(_unit1.safetyTip), reason: q.id);
    }
  });

  test('3★ 题目情境与 2★ 不同（新语境）', () {
    final level2Prompts = [
      ..._unit1.of(unit1SetU1aL2),
      ..._unit1.of(unit1SetU1bL2),
    ].map((q) => q.prompt).toSet();
    for (final q in [
      ..._unit1.of(unit1SetU1aL3),
      ..._unit1.of(unit1SetU1bL3),
    ]) {
      expect(level2Prompts.contains(q.prompt), isFalse, reason: q.id);
    }
  });

  test('3★ 作答计分：未配置间隔时不记录，配置后需新语境标记', () {
    final off = ChemistryScoring(userId: _userId);
    expect(
      off.recordAnswer(
        knowledgePointId: 'chemistry.g9.v1.u01.k001',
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
        knowledgePointId: 'chemistry.g9.v1.u01.k001',
        level: 3,
        correct: true,
        answeredAt: DateTime.utc(2026, 12, 2),
      ),
      throwsArgumentError,
    );
  });
}
