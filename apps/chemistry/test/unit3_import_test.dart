import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/unit1_question_loader.dart';
import 'package:lelexue_chemistry/content/unit_manifest.dart';

// U3-02：第 3 单元只靠数据导入即可运行（0025 第 2 条），不改代码。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('清单含第 3 单元，题组题数充足且不进第一单元复习池', () async {
    final manifest = await loadUnitManifest(rootBundle);
    expect(manifest.map((u) => u.unit), containsAll([1, 2, 3]));
    final u3 = manifest.firstWhere((u) => u.unit == 3);
    expect(u3.questionSets.map((e) => e.set), ['U3A', 'U3B', 'U3C']);
    final data = await loadUnitQuestions(rootBundle, 3);
    for (final e in u3.questionSets) {
      expect(data.of(e.set).length, greaterThanOrEqualTo(4), reason: e.set);
      expect(e.review, isFalse, reason: e.set);
    }
  });
}
