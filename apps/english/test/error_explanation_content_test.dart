import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/error_explanation.dart';
import 'package:lelexue_english/domain/error_explanation_content.dart';

void main() {
  test('Unit 1 错因库覆盖全部错误类型，且类型与键一致', () {
    for (final k in ErrorKind.values) {
      final e = unit1ErrorExplanationBank.lookup(k);
      expect(e, isNotNull, reason: '$k 缺少预写讲解');
      expect(e!.kind, k);
      expect(e.rule.trim(), isNotEmpty);
      expect(e.correctUsage.trim(), isNotEmpty);
      expect(e.whyWrong.trim(), isNotEmpty);
    }
  });
}
