// 玩法逐类通关第三批（下落选择、仪器配对）：两种屏幕（1905×840、360×640）真实点击走到结算，
// 每个玩法先故意答错一次，确认出现讲解/向导提示。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_unit1_drop_content.dart';
import 'package:lelexue_chemistry/content/experiment_models.dart';
import 'package:lelexue_chemistry/slices/experiment/fix_setup_page.dart';
import 'package:lelexue_chemistry/slices/experiment/spot_error_page.dart';
import 'package:lelexue_chemistry/slices/experiment/variable_dial_page.dart';
import 'package:lelexue_chemistry/content/practice_lab_model.dart';
import 'package:lelexue_chemistry/slices/practice_lab/air_station_page.dart';
import 'package:lelexue_chemistry/slices/practice_lab/atom_model_page.dart';
import 'package:lelexue_chemistry/slices/sim_trial/sim_trial_page.dart';
import 'package:lelexue_chemistry/content/lab_bench_model.dart';
import 'package:lelexue_chemistry/slices/lab_bench/lab_bench_page.dart';
import 'package:lelexue_chemistry/content/water_filter_model.dart';
import 'package:lelexue_chemistry/slices/water_filter/water_filter_page.dart';
import 'package:lelexue_chemistry/content/oxygen_maker_model.dart';
import 'package:lelexue_chemistry/slices/gas_trial/oxygen_maker_page.dart';
import 'package:lelexue_chemistry/content/phenomenon_model.dart';
import 'package:lelexue_chemistry/slices/phenomenon/phenomenon_page.dart';
import 'package:lelexue_chemistry/content/chemistry_unit1_match_content.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/u1_drop_select/u1_drop_select_page.dart';
import 'package:lelexue_chemistry/slices/u1_match/u1_match_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart';

import 'unit1_fixture.dart';

const _sizes = <String, Size>{
  '宽屏 1905×840': Size(1905, 840),
  '手机 360×640': Size(360, 640),
};

Future<void> _tapKey(WidgetTester t, Key k) async {
  final f = find.byKey(k);
  expect(f, findsOneWidget, reason: '找不到 $k');
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await t.pump();
}

Future<void> _tapText(WidgetTester t, String s) async {
  if (find.textContaining(s).evaluate().isEmpty) {
    final all = find
        .byType(Text)
        .evaluate()
        .map((e) => (e.widget as Text).data)
        .join(' | ');
    fail('找不到 $s；页面文字：$all');
  }
  final exact = find.text(s);
  final f = exact.evaluate().isNotEmpty
      ? exact.first
      : find.textContaining(s).first;
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await t.pump();
}

Future<void> _readSafety(WidgetTester t) async {
  if (find.text('我读完了').evaluate().isNotEmpty) await _tapText(t, '我读完了');
}

void main() {
  setUpAll(installGuideFixture);
  final scenes = parsePhenomenonScenes(
    File('assets/rj/g9a/data/chemistry_phenomena.json').readAsStringSync(),
  );
  final sets = <ExperimentSet>[
    for (var u = 1; u <= 7; u++)
      if (File('assets/rj/g9a/data/chemistry_unit${u}_experiments.json')
          .existsSync())
        parseExperimentSet(
          File('assets/rj/g9a/data/chemistry_unit${u}_experiments.json')
              .readAsStringSync(),
        ),
  ];
  final benchQs = parseLabBenchQuestions(
    File('assets/rj/g9a/data/chemistry_lab_bench.json').readAsStringSync(),
  );
  final spots = [for (final x in sets) ...x.spotErrors];
  final dials = [for (final x in sets) ...x.variableControls];
  final preds = <PredictionExperiment>[
    for (var u = 1; u <= 7; u++)
      if (File('assets/rj/g9a/data/chemistry_unit${u}_experiments.json')
          .existsSync())
        ...parseExperimentSet(
          File('assets/rj/g9a/data/chemistry_unit${u}_experiments.json')
              .readAsStringSync(),
        ).predictions,
  ];
  final drops = loadU1DropFixture();
  final unit = parseU1MatchUnit(File(u1MatchAssetPath).readAsStringSync());

  for (final e in _sizes.entries) {
    group('玩到结算 · ${e.key}', () {
      setUp(() {});
      testWidgets('下落选择：${drops.length} 题，第一题先答错看讲解，其余答对', (t) async {
        t.view.physicalSize = e.value;
        t.view.devicePixelRatio = 1.0;
        addTearDown(t.view.reset);
        final scoring = ChemistryScoring(userId: UserId('test-user'));
        await t.pumpWidget(
          MaterialApp(
            home: U1DropSelectPage(scoring: scoring, questions: drops),
          ),
        );
        for (var i = 0; i < drops.length; i++) {
          final q = drops[i];
          final right = q.answerIndex == u1DropChemicalIndex
              ? const Key('bin-chemical')
              : const Key('bin-physical');
          final wrong = q.answerIndex == u1DropChemicalIndex
              ? const Key('bin-physical')
              : const Key('bin-chemical');
          if (i == 0) {
            await _tapKey(t, wrong);
            expect(find.byKey(const Key('guide-wrong')), findsOneWidget);
            expect(find.text(q.explanation), findsOneWidget);
          } else {
            await _tapKey(t, right);
            expect(find.text('答对了。'), findsOneWidget);
          }
          await _tapText(t, i == drops.length - 1 ? '查看结果' : '下一题');
        }
        expect(find.byType(LxStars), findsOneWidget);
        expect(find.text('回到课程'), findsOneWidget);
      });

      testWidgets('现象预测：${preds.length} 个，先选错看对照，播完到结算', (t) async {
        t.view.physicalSize = e.value;
        t.view.devicePixelRatio = 1.0;
        addTearDown(t.view.reset);
        for (final p in preds) {
          final scene = scenes[p.phenomenonKey];
          expect(scene, isNotNull, reason: '${p.phenomenonKey} 没有场景');
          bool? got;
          await t.pumpWidget(
            MaterialApp(
              key: UniqueKey(),
              home: PhenomenonPage(
                experiment: p,
                scene: scene!,
                onAnswered: (c) => got = c,
              ),
            ),
          );
          await _readSafety(t);
          final wrong = (p.answerIndex + 1) % p.options.length;
          await _tapText(t, p.options[wrong]);
          expect(
            find.textContaining('这个不对哦'),
            findsOneWidget,
            reason: p.phenomenonKey,
          );
          await _tapKey(t, const Key('phenomenon-start'));
          while (find
              .byKey(const Key('phenomenon-next'))
              .evaluate()
              .isNotEmpty) {
            await _tapKey(t, const Key('phenomenon-next'));
          }
          expect(got, isFalse, reason: p.phenomenonKey);
          expect(
            find.byKey(const Key('chem-settlement')),
            findsOneWidget,
            reason: p.phenomenonKey,
          );
        }
      });

      testWidgets('水过滤：先搭错（只放细沙）看建议，改好后走到结算', (t) async {
        t.view.physicalSize = e.value;
        t.view.devicePixelRatio = 1.0;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            home: WaterFilterPage(
              scoring: ChemistryScoring(userId: UserId('u')),
              spec: parseWaterFilter(
                File('assets/rj/g9a/data/chemistry_water_filter.json')
                    .readAsStringSync(),
              ),
            ),
          ),
        );
        await _tapKey(t, const Key('wf-add-sand'));
        await _tapKey(t, const Key('wf-pour'));
        expect(find.byKey(const Key('wf-result')), findsOneWidget);
        expect(find.byKey(const Key('wf-next')), findsNothing);
        expect(find.byKey(const Key('wf-advice')), findsOneWidget);
        await _tapKey(t, const Key('wf-del-0'));
        for (final id in ['stone', 'sand', 'charcoal']) {
          await _tapKey(t, Key('wf-add-$id'));
        }
        await _tapKey(t, const Key('wf-pour'));
        await _tapKey(t, const Key('wf-next'));
        expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
      });

      testWidgets('制氧器：先接漏气管看原因，改好后走到结算', (t) async {
        t.view.physicalSize = e.value;
        t.view.devicePixelRatio = 1.0;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            home: OxygenMakerPage(
              scoring: ChemistryScoring(userId: UserId('u')),
              spec: parseOxygenMaker(
                File('assets/rj/g9a/data/chemistry_oxygen_maker.json')
                    .readAsStringSync(),
              ),
            ),
          ),
        );
        for (final k in [
          'ox-react-h2o2mno2',
          'ox-humid-yes',
          'ox-pipe-loose',
        ]) {
          await _tapKey(t, Key(k));
        }
        await _tapKey(t, const Key('ox-run'));
        expect(find.byKey(const Key('ox-next')), findsNothing);
        expect(find.textContaining('漏气'), findsWidgets);
        await _tapKey(t, const Key('ox-pipe-tight'));
        await _tapKey(t, const Key('ox-run'));
        await _tapKey(t, const Key('ox-next'));
        expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
      });

      testWidgets('找错：${spots.length} 个，先点错一处看讲解，再点全错处', (t) async {
        t.view.physicalSize = e.value;
        t.view.devicePixelRatio = 1.0;
        addTearDown(t.view.reset);
        for (final sp in spots) {
          var done = false;
          if (sp.fix != null) {
            await t.pumpWidget(
              MaterialApp(
                key: UniqueKey(),
                home: FixSetupPage(
                  experiment: sp,
                  onFinished: (_) => done = true,
                ),
              ),
            );
            await _readSafety(t);
            await _tapKey(t, const Key('fix-start'));
            expect(
              find.byKey(const Key('fix-problems')),
              findsOneWidget,
              reason: sp.id,
            );
            for (final p in sp.fix!.parts) {
              await _tapKey(t, Key('fix-part-${p.id}'));
              final right = p.states.indexWhere((x) => x.correct);
              await _tapKey(t, Key('fix-opt-${p.id}-$right'));
            }
            if (find.byKey(const Key('fix-start')).evaluate().isNotEmpty) {
              await _tapKey(t, const Key('fix-start'));
            }
            for (var i = 0; i < 60 && !done; i++) {
              if (find.byKey(const Key('fix-pour-btn')).evaluate().isEmpty) {
                break;
              }
              await t.ensureVisible(find.byKey(const Key('fix-pour-btn')));
              await t.tap(find.byKey(const Key('fix-pour-btn')));
              await t.pump(const Duration(milliseconds: 900));
            }
            expect(
              find.byKey(const Key('fix-success')),
              findsOneWidget,
              reason: sp.id,
            );
            await _tapKey(t, const Key('fix-finish'));
            expect(
              find.byKey(const Key('chem-settlement')),
              findsOneWidget,
              reason: sp.id,
            );
            continue;
          }
          await t.pumpWidget(
            MaterialApp(
              key: UniqueKey(),
              home: SpotErrorPage(
                experiment: sp,
                onFinished: (_) => done = true,
              ),
            ),
          );
          await _readSafety(t);
          final ok = sp.hotspots.where((h) => !h.isError);
          if (ok.isNotEmpty) {
            await _tapKey(t, Key('spot-${ok.first.id}'));
            expect(find.textContaining('点错 1 次'), findsWidgets, reason: sp.id);
          }
          for (final h in sp.hotspots.where((h) => h.isError)) {
            await _tapKey(t, Key('spot-${h.id}'));
          }
          await _tapKey(t, const Key('spot-finish'));
          expect(
            find.byKey(const Key('chem-settlement')),
            findsOneWidget,
            reason: sp.id,
          );
        }
      });

      testWidgets('变量旋钮：${dials.length} 个，先同时改两个看提示，再只改目标', (t) async {
        t.view.physicalSize = e.value;
        t.view.devicePixelRatio = 1.0;
        addTearDown(t.view.reset);
        for (final d in dials) {
          var done = false;
          await t.pumpWidget(
            MaterialApp(
              key: UniqueKey(),
              home: VariableDialPage(
                experiment: d,
                onFinished: (_) => done = true,
              ),
            ),
          );
          await _readSafety(t);
          final other = d.factors.firstWhere((f) => f != d.varied);
          await _tapKey(t, Key('dial-$other'));
          await _tapKey(t, Key('dial-${d.varied}'));
          await _tapText(t, '试一试');
          expect(find.textContaining('一次只改一个'), findsOneWidget, reason: d.id);
          expect(done, isFalse, reason: d.id);
          await _tapKey(t, Key('dial-$other'));
          await _tapText(t, '试一试');
          expect(done, isTrue, reason: d.id);
          expect(
            find.byKey(const Key('dial-done')),
            findsOneWidget,
            reason: d.id,
          );
        }
      });

      testWidgets('低碳与家用燃料：先不调就提交看建议，调好后到结算', (t) async {
        t.view.physicalSize = e.value;
        t.view.devicePixelRatio = 1.0;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            home: LowCarbonPage(scoring: ChemistryScoring(userId: UserId('u'))),
          ),
        );
        await _tapKey(t, const Key('sim-submit'));
        expect(find.byKey(const Key('sim-next')), findsNothing);
        expect(find.byKey(const Key('sim-advice')), findsOneWidget);
        for (final x in {
          'sim-clean': 5.0,
          'sim-saving': 3.0,
          'sim-trees': 3.0,
          'sim-capture': 4.0,
        }.entries) {
          await t.ensureVisible(find.byKey(Key(x.key)));
          t.widget<Slider>(find.byKey(Key(x.key))).onChanged!(x.value);
          await t.pump();
        }
        await _tapKey(t, const Key('sim-submit'));
        await _tapKey(t, const Key('sim-next'));
        expect(find.byKey(const Key('chem-settlement')), findsOneWidget);

        await t.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: HomeFuelPage(scoring: ChemistryScoring(userId: UserId('u'))),
          ),
        );
        await _tapKey(t, const Key('sim-submit'));
        expect(find.byKey(const Key('sim-next')), findsNothing);
        await t.ensureVisible(find.byKey(const Key('sim-air')));
        t.widget<Slider>(find.byKey(const Key('sim-air'))).onChanged!(45);
        await t.pump();
        await _tapKey(t, const Key('sim-vent'));
        await _tapKey(t, const Key('sim-submit'));
        await _tapKey(t, const Key('sim-next'));
        expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
      });

      testWidgets('空气检测站：先接错顺序看提示，改对后评价通关', (t) async {
        t.view.physicalSize = e.value;
        t.view.devicePixelRatio = 1.0;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            home: AirStationPage(
              scoring: ChemistryScoring(userId: UserId('u')),
              spec: parseAirStation(
                File('assets/rj/g9a/data/chemistry_air_station.json')
                    .readAsStringSync(),
              ),
            ),
          ),
        );
        await _tapKey(t, const Key('as-site-road'));
        expect(find.textContaining('还没选传感器'), findsOneWidget);
        await _tapKey(t, const Key('as-sensor-s-so2'));
        await _tapKey(t, const Key('as-slot-0-计算机'));
        await _tapKey(t, const Key('as-slot-1-传感器'));
        await _tapKey(t, const Key('as-slot-2-数据采集器'));
        await _tapKey(t, const Key('as-site-road'));
        expect(find.textContaining('连接顺序不对'), findsOneWidget);
        await _tapKey(t, const Key('as-slot-0-传感器'));
        await _tapKey(t, const Key('as-slot-1-数据采集器'));
        await _tapKey(t, const Key('as-slot-2-计算机'));
        await _tapKey(t, const Key('as-site-road'));
        await _tapKey(t, const Key('as-site-factory'));
        expect(find.byKey(const Key('as-missing')), findsOneWidget);
        await _tapKey(t, const Key('as-sensor-s-pm25'));
        await _tapKey(t, const Key('as-site-road'));
        await _tapKey(t, const Key('as-site-factory'));
        await _tapKey(t, const Key('as-eval-road'));
        await _tapKey(t, const Key('as-eval-factory'));
        expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
      });

      testWidgets('原子模型：先选错模型看理由，检验完选出核式模型', (t) async {
        t.view.physicalSize = e.value;
        t.view.devicePixelRatio = 1.0;
        addTearDown(t.view.reset);
        final spec = parseAtomModel(
          File('assets/rj/g9a/data/chemistry_atom_model.json')
              .readAsStringSync(),
        );
        await t.pumpWidget(
          MaterialApp(
            home: AtomModelPage(
              scoring: ChemistryScoring(userId: UserId('u')),
              spec: spec,
            ),
          ),
        );
        await _tapKey(t, const Key('am-test-electron'));
        await _tapKey(t, const Key('am-model-dalton'));
        expect(find.textContaining('✗ 说不通'), findsOneWidget);
        for (final m in spec.models) {
          for (final p in spec.phenomena) {
            await _tapKey(t, Key('am-test-${p.id}'));
            await _tapKey(t, Key('am-model-${m.id}'));
          }
        }
        await _tapKey(t, const Key('am-final-dalton'));
        expect(find.byKey(const Key('am-final-msg')), findsOneWidget);
        await _tapKey(t, const Key('am-final-rutherford'));
        expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
      });

      testWidgets('实验台：${benchQs.length} 组，每组先做错一步看提示，再按步骤做完', (t) async {
        t.view.physicalSize = e.value;
        t.view.devicePixelRatio = 1.0;
        addTearDown(t.view.reset);
        Future<void> run(String app, String act) async {
          for (final k in ['lab-app-$app', 'lab-act-$act', 'lab-run']) {
            await _tapKey(t, Key(k));
          }
        }

        for (final q in benchQs) {
          await t.pumpWidget(
            MaterialApp(
              key: UniqueKey(),
              home: LabBenchPage(
                scoring: ChemistryScoring(userId: UserId('u')),
                question: q,
              ),
            ),
          );
          await _readSafety(t);
          final wrongAct = q.actions.firstWhere((a) => a != q.steps[0].action);
          await run(q.steps[0].apparatus, wrongAct);
          expect(
            find.byKey(const Key('lab-hint')),
            findsOneWidget,
            reason: q.id,
          );
          for (final st in q.steps) {
            await run(st.apparatus, st.action);
          }
          expect(
            find.byKey(const Key('chem-settlement')),
            findsOneWidget,
            reason: q.id,
          );
        }
      });

      testWidgets('仪器配对：${unit.rounds.length} 轮，第一件先配错看讲解', (t) async {
        t.view.physicalSize = e.value;
        t.view.devicePixelRatio = 1.0;
        addTearDown(t.view.reset);
        final scoring = ChemistryScoring(userId: UserId('test-user'));
        await t.pumpWidget(
          MaterialApp(
            home: U1MatchPage(scoring: scoring, unit: unit),
          ),
        );
        for (var r = 0; r < unit.rounds.length; r++) {
          final round = unit.rounds[r];
          for (var i = 0; i < round.instruments.length; i++) {
            await _tapKey(t, Key('instrument-$i'));
            final ok = round.correctUseIndexes[i];
            final use = (r == 0 && i == 0) ? (ok + 1) % round.uses.length : ok;
            await _tapKey(t, Key('use-$use'));
            if (r == 0 && i == 0) {
              expect(find.byKey(const Key('guide-wrong')), findsOneWidget);
              expect(find.text(round.explanations[0]), findsOneWidget);
            } else {
              expect(find.text(round.explanations[i]), findsOneWidget);
            }
          }
          await _tapKey(t, const Key('next-round'));
        }
        expect(find.byType(LxStars), findsOneWidget);
        expect(find.text('回到课程'), findsOneWidget);
      });
    });
  }
}
