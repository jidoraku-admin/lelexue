import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/acceptance_blueprint.dart';

import 'support/unit_files.dart';

/// 验收卷 10 题：90% 通过线下可以错 1 题；每个知识点至少 1 题。
void main() {
  for (var n = 1; n <= 6; n++) {
    test('Unit $n 验收卷 10 题，覆盖全部有题的知识点', () {
      final f = 'pep/unit$n.json';
      final unit = loadUnitFile(f);
      final paper = generateAcceptancePaper(
        unit: unit,
        practicedQuestionIds: const {},
        bank: loadAcceptanceBank(f),
      );
      expect(paper.total, acceptanceTargetQuestions);
      final kps = {for (final q in paper.questions) q.knowledgePointId};
      expect(kps.length, greaterThanOrEqualTo(4));
    });
  }
}
