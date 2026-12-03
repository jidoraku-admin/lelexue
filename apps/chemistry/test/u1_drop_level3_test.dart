import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_unit1_content.dart';
import 'package:lelexue_chemistry/content/chemistry_unit1_drop_content.dart';
import 'package:lelexue_chemistry/content/chemistry_unit1_drop_level2_content.dart';
import 'package:lelexue_chemistry/content/chemistry_unit1_drop_level3_content.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';

void main() {
  final raw = File(u1DropLevel3AssetPath).readAsStringSync();
  final questions = parseU1DropLevel3(raw);

  test('下落选择 3★ 数据文件解析通过，题数不少于最少作答数', () {
    expect(questions.length, greaterThanOrEqualTo(ChemistryScoring.minAttempts));
  });

  test('下落选择 3★ 题目结构合法：固定两个选项，知识点 k001，3★', () {
    for (final q in questions) {
      expect(q.knowledgePointId, 'chemistry.g9.v1.u01.k001', reason: q.id);
      expect(q.level, 3, reason: q.id);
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

  test('下落选择 3★ 答案两类都出现', () {
    final chem = questions.where((q) => q.answerIndex == u1DropChemicalIndex).length;
    final phys = questions.where((q) => q.answerIndex == u1DropPhysicalIndex).length;
    expect(chem, greaterThanOrEqualTo(2));
    expect(phys, greaterThanOrEqualTo(2));
  });

  test('下落选择 3★ 题目 id 与其他 U1 题目均不重复', () {
    final ids = [
      ...u1DropQuestions,
      ...parseU1DropLevel2(File(u1DropLevel2AssetPath).readAsStringSync()),
      ...questions,
      ...u1aQuestions,
      ...u1bQuestions,
    ].map((q) => q.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  test('解析拒绝非法答案字段', () {
    expect(
      () => parseU1DropLevel3(
        '{"knowledgePointId":"chemistry.g9.v1.u01.k001","level":3,'
        '"questions":[{"id":"x","prompt":"p","answer":"maybe","explanation":"e"}]}',
      ),
      throwsFormatException,
    );
  });
}
