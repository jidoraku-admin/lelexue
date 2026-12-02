import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_unit1_drop_content.dart';
import 'package:lelexue_chemistry/content/chemistry_unit1_drop_level2_content.dart';
import 'package:lelexue_chemistry/content/chemistry_unit1_content.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';

void main() {
  test('下落选择 2★ 题目结构合法：固定两个选项，知识点 k001，2★', () {
    expect(
      u1DropLevel2Questions.length,
      greaterThanOrEqualTo(ChemistryScoring.minAttempts),
    );
    for (final q in u1DropLevel2Questions) {
      expect(q.knowledgePointId, 'chemistry.g9.v1.u01.k001', reason: q.id);
      expect(q.level, 2, reason: q.id);
      expect(q.options, u1DropOptions, reason: q.id);
      expect(
        q.answerIndex == u1DropChemicalIndex || q.answerIndex == u1DropPhysicalIndex,
        isTrue,
        reason: q.id,
      );
      expect(q.explanation.trim(), isNotEmpty, reason: q.id);
      expect(q.prompt.trim(), isNotEmpty, reason: q.id);
    }
  });

  test('下落选择 2★ 答案两类都出现', () {
    final chem = u1DropLevel2Questions
        .where((q) => q.answerIndex == u1DropChemicalIndex)
        .length;
    final phys = u1DropLevel2Questions
        .where((q) => q.answerIndex == u1DropPhysicalIndex)
        .length;
    expect(chem, greaterThanOrEqualTo(2));
    expect(phys, greaterThanOrEqualTo(2));
  });

  test('下落选择 2★ 题目 id 与其他 U1 题目均不重复', () {
    final ids = [
      ...u1DropQuestions,
      ...u1DropLevel2Questions,
      ...u1aQuestions,
      ...u1bQuestions,
    ].map((q) => q.id).toList();
    expect(ids.toSet().length, ids.length);
  });
}
