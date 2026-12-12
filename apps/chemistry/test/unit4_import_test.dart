import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/unit1_question_loader.dart';
import 'package:lelexue_chemistry/content/unit_manifest.dart';

// U4-02：第 4 单元只靠数据导入即可运行（0025 第 2 条），不改代码。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('清单含第 4 单元，题组题数充足且不进第一单元复习池', () async {
    final manifest = await loadUnitManifest(rootBundle);
    expect(manifest.map((u) => u.unit), containsAll([1, 2, 3, 4]));
    final u4 = manifest.firstWhere((u) => u.unit == 4);
    expect(u4.questionSets.map((e) => e.set), ['U4A', 'U4B', 'U4C']);
    final data = await loadUnitQuestions(rootBundle, 4);
    for (final e in u4.questionSets) {
      expect(data.of(e.set).length, greaterThanOrEqualTo(4), reason: e.set);
      expect(e.review, isFalse, reason: e.set);
    }
  });
}
