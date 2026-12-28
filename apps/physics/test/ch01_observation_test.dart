import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:lelexue_physics/ch01_observation.dart';
import 'package:lelexue_physics/ch01_observation_page.dart';
import 'package:material_ui/material_ui.dart';

// 测试夹具（仅用于测试，不是题库数据；正式题目由 PH-111-c 提供）。
const _fixture = '''
{"id":"fixture-slope","prompt":"夹具题干","conditionLabel":"斜面坡度",
 "trials":[
  {"level":1,"distanceM":1.0,"timeS":4.0},
  {"level":2,"distanceM":1.0,"timeS":2.0},
  {"level":3,"distanceM":1.0,"timeS":1.0}]}
''';

void main() {
  group('观测关数据与判定', () {
    test('正确答案由数据推出：坡度升高、时间变短 → 变大', () {
      final s = ObservationScenario.parse(_fixture);
      expect(s.correctTrend, SpeedTrend.faster);
      expect(s.isPredictionCorrect(SpeedTrend.faster), isTrue);
      expect(s.isPredictionCorrect(SpeedTrend.slower), isFalse);
      expect(s.isPredictionCorrect(SpeedTrend.same), isFalse);
      expect(s.trialAt(0).speedMps, closeTo(0.25, 1e-12));
    });

    test('速度不变与变小的数据也能判定', () {
      final same = ObservationScenario(
        id: 'a',
        prompt: 'p',
        conditionLabel: 'c',
        trials: const [
          ObservationTrial(level: 1, distanceM: 2, timeS: 1),
          ObservationTrial(level: 2, distanceM: 4, timeS: 2),
        ],
      );
      expect(same.correctTrend, SpeedTrend.same);
      final slower = ObservationScenario(
        id: 'b',
        prompt: 'p',
        conditionLabel: 'c',
        trials: const [
          ObservationTrial(level: 1, distanceM: 2, timeS: 1),
          ObservationTrial(level: 2, distanceM: 2, timeS: 2),
        ],
      );
      expect(slower.correctTrend, SpeedTrend.slower);
    });

    test('结论文字取自数据，对错分别提示', () {
      final s = ObservationScenario.parse(_fixture);
      final ui = parseObservationUi(
        File('assets/pep/g8a/data/ch01_observation.json').readAsStringSync(),
      );
      expect(s.conclusion(SpeedTrend.faster, ui), startsWith('预测正确'));
      expect(s.conclusion(SpeedTrend.faster, ui), contains('1.00 m/s'));
      expect(s.conclusion(SpeedTrend.slower, ui), startsWith('预测与观测不一致'));
    });

    test('非法数据被拒绝', () {
      expect(
        () => ObservationScenario.parse('[]'),
        throwsA(isA<ObservationFormatException>()),
      );
      expect(
        () => ObservationScenario.parse('{"id":"x"}'),
        throwsA(isA<ObservationFormatException>()),
      );
      ObservationScenario build(List<ObservationTrial> t) =>
          ObservationScenario(
            id: 'x',
            prompt: 'p',
            conditionLabel: 'c',
            trials: t,
          );
      expect(
        () => build(const [ObservationTrial(level: 1, distanceM: 1, timeS: 1)]),
        throwsA(isA<ObservationFormatException>()),
      );
      expect(
        () => build(const [
          ObservationTrial(level: 1, distanceM: 1, timeS: 0),
          ObservationTrial(level: 2, distanceM: 1, timeS: 1),
        ]),
        throwsA(isA<ObservationFormatException>()),
      );
      expect(
        () => build(const [
          ObservationTrial(level: 2, distanceM: 1, timeS: 1),
          ObservationTrial(level: 2, distanceM: 1, timeS: 1),
        ]),
        throwsA(isA<ObservationFormatException>()),
      );
      expect(
        () => build(const [
          ObservationTrial(level: 1, distanceM: 1, timeS: 4),
          ObservationTrial(level: 2, distanceM: 1, timeS: 2),
          ObservationTrial(level: 3, distanceM: 1, timeS: 3),
        ]),
        throwsA(isA<ObservationFormatException>()),
      );
    });
  });

  group('观测关页面', () {
    Future<void> pump(WidgetTester tester) {
      tester.view.physicalSize = const Size(800, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      return tester.pumpWidget(
        MaterialApp(
          home: Ch01ObservationPage(
            scenario: ObservationScenario.parse(_fixture),
            ui: parseObservationUi(
              File('assets/pep/g8a/data/ch01_observation.json')
                  .readAsStringSync(),
            ),
          ),
        ),
      );
    }

    testWidgets('先预测才出现调节与对照；调过两档后才可对照', (tester) async {
      await pump(tester);
      expect(find.byKey(const Key('obs-slider')), findsNothing);
      await tester.tap(find.byKey(const Key('obs-predict-faster')));
      await tester.pump();
      expect(find.byKey(const Key('obs-slider')), findsOneWidget);
      var btn = tester.widget<LxButton>(find.byKey(const Key('obs-compare')));
      expect(btn.onPressed, isNull);

      final slider = tester.widget<Slider>(find.byKey(const Key('obs-slider')));
      // 只调档位、不放小车：仍不可对照（PH-IN-163）
      await tester.ensureVisible(find.byKey(const Key('obs-sim-play')));
      await tester.tap(find.byKey(const Key('obs-sim-play')));
      await tester.pump();
      slider.onChanged!(2);
      await tester.pump();
      expect(find.textContaining('第 3 档'), findsWidgets);
      btn = tester.widget<LxButton>(find.byKey(const Key('obs-compare')));
      expect(btn.onPressed, isNull);
      await tester.ensureVisible(find.byKey(const Key('obs-sim-play')));
      await tester.tap(find.byKey(const Key('obs-sim-play')));
      await tester.pump();
      btn = tester.widget<LxButton>(find.byKey(const Key('obs-compare')));
      expect(btn.onPressed, isNotNull);

      await tester.ensureVisible(find.byKey(const Key('obs-compare')));
      await tester.tap(find.byKey(const Key('obs-compare')));
      await tester.pump();
      expect(find.byKey(const Key('obs-conclusion')), findsOneWidget);
      expect(find.textContaining('预测正确'), findsOneWidget);
    });

    testWidgets('预测错误时给出不一致提示，且预测不可更改', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(const Key('obs-predict-slower')));
      await tester.pump();
      final other = tester.widget<ChoiceTile>(
        find.descendant(
          of: find.byKey(const Key('obs-predict-faster')),
          matching: find.byType(ChoiceTile),
        ),
      );
      expect(other.onTap, isNull);
      await tester.tap(find.byKey(const Key('obs-sim-play')));
      await tester.pump();
      tester.widget<Slider>(find.byKey(const Key('obs-slider'))).onChanged!(1);
      await tester.pump();
      await tester.tap(find.byKey(const Key('obs-sim-play')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('obs-compare')));
      await tester.tap(find.byKey(const Key('obs-compare')));
      await tester.pump();
      expect(find.textContaining('预测与观测不一致'), findsOneWidget);
    });
  });
}
