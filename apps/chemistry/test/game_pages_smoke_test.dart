import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/basket_model.dart';
import 'package:lelexue_chemistry/content/build_loader.dart';
import 'package:lelexue_chemistry/content/build_run_model.dart';
import 'package:lelexue_chemistry/content/experiment_models.dart';
import 'package:lelexue_chemistry/content/lab_bench_model.dart';
import 'package:lelexue_chemistry/content/particle_bench_model.dart';
import 'package:lelexue_chemistry/content/phenomenon_model.dart';
import 'package:lelexue_chemistry/content/sort_loader.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/basket/basket_page.dart';
import 'package:lelexue_chemistry/slices/experiment/spot_error_page.dart';
import 'package:lelexue_chemistry/slices/experiment/variable_dial_page.dart';
import 'package:lelexue_chemistry/slices/f01_build/build_page.dart';
import 'package:lelexue_chemistry/slices/f01_build/build_run_page.dart';
import 'package:lelexue_chemistry/slices/f02_sort/sort_page.dart';
import 'package:lelexue_chemistry/slices/lab_bench/lab_bench_page.dart';
import 'package:lelexue_chemistry/slices/particle/particle_bench_page.dart';
import 'package:lelexue_chemistry/slices/phenomenon/phenomenon_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

import 'unit1_fixture.dart';

import 'package:lelexue_chemistry/slices/e1_collect_method/e1_page.dart';

// C-IN-38：每个重做游戏页在 390、1280 宽能打开、不溢出、内容不为空。
String _d(String f) => File('assets/rj/g9a/data/$f').readAsStringSync();

ChemistryScoring _s() => ChemistryScoring(userId: UserId('smoke'));

final Map<String, Widget Function()> _pages = {
  '分类篮': () => BasketPage(
    scoring: _s(),
    question: parseBasketQuestions(_d('chemistry_basket.json')).first,
  ),
  '实验台': () => LabBenchPage(
    scoring: _s(),
    question: parseLabBenchQuestions(_d('chemistry_lab_bench.json')).first,
  ),
  '搭建': () => BuildPage(
    scoring: _s(),
    question: parseBuildQuestions(_d('chemistry_unit2_build.json')).first,
  ),
  '试运行': () {
    final q = parseBuildQuestions(_d('chemistry_unit2_build.json'))
        .firstWhere((b) => buildRunKey(b) == 'B2-1');
    return BuildRunPage(
      scoring: _s(),
      question: q,
      run: parseBuildRunSpecs(_d('chemistry_build_run.json'))['B2-1']!,
    );
  },
  '排序': () => SortPage(
    scoring: _s(),
    question: parseSortQuestions(_d('chemistry_unit2_sort.json')).first,
  ),
  '粒子台': () => ParticleBenchPage(
    scoring: _s(),
    task: parseParticleTasks(_d('chemistry_particle_tasks.json')).first,
  ),
  '现象': () {
    final e = parseExperimentSet(_d('chemistry_unit2_experiments.json'))
        .predictions
        .first;
    return PhenomenonPage(
      experiment: e,
      scene: parsePhenomenonScenes(
        _d('chemistry_phenomena.json'),
      )[e.phenomenonKey]!,
    );
  },
  '找错': () => SpotErrorPage(
    experiment: parseExperimentSet(_d('chemistry_unit4_experiments.json'))
        .spotErrors
        .first,
  ),
  '控制变量': () => VariableDialPage(
    experiment: parseExperimentSet(_d('chemistry_unit7_experiments.json'))
        .variableControls
        .first,
  ),
};

void main() {
  for (final w in [390.0, 1280.0]) {
    for (final e in _pages.entries) {
      testWidgets('${e.key} @$w：能打开、内容非空、不溢出', (tester) async {
        tester.view.physicalSize = Size(w, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(home: e.value()));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        expect(find.byType(Text), findsWidgets, reason: '不得整屏空白');
        final interactive = find.byWidgetPredicate(
          (x) => x is InkWell || x is GestureDetector || x is ButtonStyleButton,
        );
        expect(interactive, findsWidgets, reason: '应有可操作控件');
      });
    }
  }

  for (final w in [390.0, 1280.0]) {
    testWidgets('结算页 @$w：玩到最后显示结果、不溢出', (tester) async {
      tester.view.physicalSize = Size(w, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: E1Page(scoring: _s(), questions: e1Questions),
        ),
      );
      for (final q in e1Questions) {
        await tester.tap(find.text(q.options[q.answerIndex]));
        await tester.pump();
        await tester.tap(find.text(q == e1Questions.last ? '查看结果' : '下一题'));
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
      expect(find.textContaining('本轮答对'), findsOneWidget);
    });
  }
}
