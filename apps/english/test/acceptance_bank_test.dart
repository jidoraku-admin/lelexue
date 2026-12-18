import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/acceptance_bank.dart';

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
    expect(qs.single.answer, 1);
  });

  for (var n = 1; n <= 6; n++) {
    // PEP 单元的关卡题暂未标注知识点，UnitAcceptance.generate 无法直接用于 PEP 单元；
    // 这里先核对每个单元的验收题库本身可用：能解析，且题目都带知识点。
    test('Unit $n：验收题库可解析，题目都带知识点', () {
      final bank = loadAcceptanceBank('pep/unit$n.json');
      expect(bank, isNotEmpty);
      for (final q in bank) {
        expect(q.knowledgePointId, isNotNull, reason: '${q.id} 缺知识点');
      }
    });
  }
}
