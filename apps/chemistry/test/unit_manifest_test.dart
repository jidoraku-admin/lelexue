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

  test('第二单元只靠清单运行：8 个入口（2★、3★ 各 4），按知识点取题均非空', () async {
    final manifest = await loadUnitManifest(rootBundle);
    final u2 = manifest.firstWhere((u) => u.unit == 2);
    expect(u2.questionSets.length, 8);
    final set = await loadUnitQuestions(rootBundle, 2);
    for (final e in u2.questionSets) {
      final qs = set
          .of(e.set)
          .where(
            (q) =>
                e.knowledgePointId == null ||
                q.knowledgePointId == e.knowledgePointId,
          )
          .toList();
      expect(qs, isNotEmpty, reason: e.label);
      expect(e.review, isFalse);
    }
  });
}
