import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/unit1_question_loader.dart';
import 'package:lelexue_chemistry/content/unit_manifest.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('单元题目路径按单元号生成，第一单元路径不变', () {
    expect(unitQuestionsAssetPath(1), unit1QuestionsAssetPath);
    expect(
      unitQuestionsAssetPath(2),
      'assets/data/chemistry_unit2_questions.json',
    );
  });

  test('清单中每个题组都能在对应单元数据里找到', () async {
    final manifest = await loadUnitManifest(rootBundle);
    expect(manifest.map((u) => u.unit), contains(1));
    for (final unit in manifest) {
      final set = await loadUnitQuestions(rootBundle, unit.unit);
      for (final entry in unit.questionSets) {
        expect(set.of(entry.set), isNotEmpty, reason: entry.set);
      }
    }
  });

  test('第一单元清单与旧的 6 个题组一致', () async {
    final manifest = await loadUnitManifest(rootBundle);
    final u1 = manifest.firstWhere((u) => u.unit == 1);
    expect(u1.questionSets.map((e) => e.set), [
      unit1SetU1aL1,
      unit1SetU1bL1,
      unit1SetU1aL2,
      unit1SetU1bL2,
      unit1SetU1aL3,
      unit1SetU1bL3,
    ]);
    expect(u1.questionSets.every((e) => e.review), isTrue);
    expect(u1.questionSets.last.safetyNotice, isNotNull);
  });

  test('清单格式错误时抛出 FormatException', () {
    expect(() => parseUnitManifest('[]'), throwsFormatException);
    expect(() => parseUnitManifest('{"units":[]}'), throwsFormatException);
    expect(
      () => parseUnitManifest(
        '{"units":[{"unit":1,"title":"a","questionSets":[]},'
        '{"unit":1,"title":"b","questionSets":[]}]}',
      ),
      throwsFormatException,
    );
  });
}
