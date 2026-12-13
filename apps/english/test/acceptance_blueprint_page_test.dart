import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/acceptance_bank.dart';
import 'package:lelexue_english/domain/acceptance_blueprint.dart';
import 'package:lelexue_english/domain/unit_acceptance.dart';

import 'support/unit_files.dart';

/// WBS 12.2（EN-T-213）：页面生成验收卷走蓝图，新题不够时退回旧逻辑。
void main() {
  final unit = loadUnitFile('unit1.json');
  final bank = parseAcceptanceBank(
    File('assets/data/question_bank/unit1_choose.json').readAsStringSync(),
  );
  final practiced = {
    for (final l in unit.levels)
      for (final q in l.questions) q.id,
  };
  final kpCount = const UnitAcceptance().knowledgePointIds(unit).length;

  test('做完关卡后，蓝图卷全部来自题库且没做过，每个知识点一题', () {
    final paper = generateAcceptancePaper(
      unit: unit,
      practicedQuestionIds: practiced,
      bank: bank,
    );
    expect(paper.questions.length, kpCount);
    final bankIds = bank.map((q) => q.id).toSet();
    for (final q in paper.questions) {
      expect(bankIds, contains(q.id));
      expect(practiced, isNot(contains(q.id)));
    }
  });

  test('传入上一份卷子时，生成的组合与上一份不同', () {
    final first = generateAcceptancePaper(
      unit: unit,
      practicedQuestionIds: practiced,
      bank: bank,
    );
    final ids = first.questions.map((q) => q.id).toList();
    final second = generateAcceptancePaper(
      unit: unit,
      practicedQuestionIds: practiced,
      bank: bank,
      previousPaperIds: ids,
    );
    expect(second.questions.map((q) => q.id).toList(), isNot(ids));
  });

  test('没有题库时退回旧逻辑，仍能出卷', () {
    final paper = generateAcceptancePaper(
      unit: unit,
      practicedQuestionIds: practiced,
    );
    expect(paper.questions, isNotEmpty);
  });
}
