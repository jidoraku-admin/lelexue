import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/build_loader.dart';
import 'package:lelexue_chemistry/content/experiment_models.dart';
import 'package:lelexue_chemistry/content/sort_loader.dart';
import 'package:lelexue_chemistry/content/unit1_question_loader.dart';
import 'package:lelexue_chemistry/content/unit1_experiment_loader.dart';
import 'package:lelexue_chemistry/content/unit2_experiment_loader.dart';
import 'package:lelexue_chemistry/content/unit3_experiment_loader.dart';
import 'package:lelexue_chemistry/content/unit4_experiment_loader.dart';
import 'package:lelexue_chemistry/content/unit5_experiment_loader.dart';
import 'package:lelexue_chemistry/content/unit6_experiment_loader.dart';
import 'package:lelexue_chemistry/content/unit7_experiment_loader.dart';
import 'package:lelexue_chemistry/content/unit_manifest.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('单元题目路径按单元号生成，第一单元路径不变', () {
    expect(unitQuestionsAssetPath(1), unit1QuestionsAssetPath);
    expect(
      unitQuestionsAssetPath(2),
      'assets/rj/g9a/data/chemistry_unit2_questions.json',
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

  test('清单 experiments 的每个入口都能在对应数据里找到（CX-01）', () async {
    final manifest = await loadUnitManifest(rootBundle);
    final loaders = <int, Future<ExperimentSet> Function()>{
      1: () => loadUnit1Experiments(rootBundle),
      2: () => loadUnit2Experiments(rootBundle),
      3: () => loadUnit3Experiments(rootBundle),
      4: () => loadUnit4Experiments(rootBundle),
      5: () => loadUnit5Experiments(rootBundle),
      6: () => loadUnit6Experiments(rootBundle),
      7: () => loadUnit7Experiments(rootBundle),
    };
    final buildIds = <String>{
      ...(await loadUnit2Builds(rootBundle)).map((e) => e.id),
      ...(await loadUnit4Builds(rootBundle)).map((e) => e.id),
      ...(await loadUnit45Builds(rootBundle)).map((e) => e.id),
      ...(await loadMoreBuilds(rootBundle)).map((e) => e.id),
    };
    final sortIds = <String>{
      ...(await loadUnit2Sorts(rootBundle)).map((e) => e.id),
      ...(await loadMoreSorts(rootBundle)).map((e) => e.id),
    };
    var total = 0;
    for (final unit in manifest) {
      final load = loaders[unit.unit];
      final set = load == null ? null : await load();
      final known = <String>{
        if (set != null) ...[
          ...set.predictions.map((e) => e.id),
          ...set.variableControls.map((e) => e.id),
          ...set.spotErrors.map((e) => e.id),
          ...set.choices.map((e) => e.id),
          ...set.matches.map((e) => e.id),
        ],
      };
      for (final e in unit.experiments) {
        total++;
        final ok = switch (e.kind) {
          'build' => buildIds.contains(e.id),
          'sort' => sortIds.contains(e.id),
          _ => known.contains(e.id),
        };
        expect(ok, isTrue, reason: '${unit.unit} ${e.id} ${e.kind}');
      }
    }
    expect(total, greaterThan(0));
  });

  test('experiments 字段格式错误时抛出 FormatException', () {
    String withExperiments(String experiments) =>
        '{"units":[{"unit":1,"title":"a","questionSets":[],'
        '"experiments":$experiments}]}';
    expect(
      () => parseUnitManifest(
        withExperiments('[{"id":"a","kind":"x","label":"l"}]'),
      ),
      throwsFormatException,
    );
    expect(
      () => parseUnitManifest(
        withExperiments(
          '[{"id":"a","kind":"sort","label":"l"},'
          '{"id":"a","kind":"sort","label":"l"}]',
        ),
      ),
      throwsFormatException,
    );
    expect(
      () => parseUnitManifest(withExperiments('{}')),
      throwsFormatException,
    );
  });
}
