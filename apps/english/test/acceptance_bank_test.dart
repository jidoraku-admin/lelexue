import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/acceptance_bank.dart';
import 'package:lelexue_english/domain/acceptance_blueprint.dart';

import 'support/unit_files.dart';

// 验收卷从题库抽题（总监 2026-12-13 中事 A2）：按单元号读取题库，第 2 单元以后直接可用。
void main() {
  test('题库路径按单元号推出', () {
    expect(
      AcceptanceBankRepository.bankPathFor('assets/data/pep/unit2.json'),
      'assets/data/pep/question_bank/unit2_choose.json',
    );
  });

  test('格式不对的题跳过，合格题带知识点', () {
    const src = '''
{"questions": [
  {"id": "a", "knowledgePoints": ["k1"], "stem": {"text": "Q"},
   "options": [{"text": "x"}, {"text": "y"}], "answer": {"index": 1},
   "explanation": {"text": "e"}},
  {"id": "b", "knowledgePoints": [], "stem": {"text": "Q"},
   "options": [{"text": "x"}], "answer": {"index": 0}},
  {"id": "c", "knowledgePoints": ["k1"], "stem": {"text": "Q"},
   "options": [{"text": "x"}], "answer": {"index": 3}}
]}''';
    final qs = parseAcceptanceBank(src);
    expect(qs.map((q) => q.id), ['a']);
    expect(qs.single.knowledgePointId, 'k1');
    expect(qs.single.options[qs.single.answer], 'y');
  });

  for (var n = 1; n <= 6; n++) {
    test('PEP Unit $n：验收卷全部来自题库且没做过', () {
      final unit = loadUnitFile('pep/unit$n.json');
      final bank = loadAcceptanceBank('pep/unit$n.json');
      final practiced = <String>{};
      final paper = generateAcceptancePaper(
        unit: unit,
        practicedQuestionIds: practiced,
        bank: bank,
      );
      final bankIds = bank.map((q) => q.id).toSet();
      expect(paper.questions, isNotEmpty);
      for (final q in paper.questions) {
        expect(bankIds, contains(q.id), reason: '${q.id} 应来自题库');
        expect(practiced, isNot(contains(q.id)));
      }
    });
  }

  // EN-T-459：验收卷读题库时要带题库的 shuffleSalt，正确答案各位置占比 18%～62% 内
  // （U4 验收卷修前 60% 在第 1 项，修后 40%）；此处防回归，上限取 50%。
  for (var n = 1; n <= 6; n++) {
    test('PEP Unit $n：验收卷题库正确答案位置分布不偏', () {
      final bank = loadAcceptanceBank('pep/unit$n.json');
      final counts = <int, int>{};
      for (final q in bank) {
        counts[q.answer] = (counts[q.answer] ?? 0) + 1;
      }
      expect(bank, isNotEmpty);
      for (final c in counts.values) {
        expect(c / bank.length, lessThanOrEqualTo(0.5),
            reason: 'U$n 位置分布 $counts');
      }
    });
  }
}
