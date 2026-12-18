import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/acceptance_blueprint.dart';
import 'package:lelexue_english/domain/unit_acceptance.dart';

import 'support/unit_files.dart';

/// WBS 12.2（EN-T-213）：页面生成验收卷走蓝图，新题不够时退回旧逻辑。
void main() {
  final unit = loadUnitFile('pep/unit1.json');
  final bank = loadAcceptanceBank('pep/unit1.json');
  // PEP 单元数据没有关卡题，学生已做的题从空集合起算。
  final practiced = <String>{};

  test('蓝图卷全部来自题库且没做过', () {
    final paper = generateAcceptancePaper(
      unit: unit,
      practicedQuestionIds: practiced,
      bank: bank,
    );
    expect(paper.questions, isNotEmpty);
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

  test('没有题库、单元也没有关卡题时，明确报错而不是出空卷', () {
    expect(
      () =>
          generateAcceptancePaper(unit: unit, practicedQuestionIds: practiced),
      throwsA(isA<AcceptanceException>()),
    );
  });
}
