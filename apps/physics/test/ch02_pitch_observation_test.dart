import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/unlocked_storage.dart';

import 'package:lelexue_physics/ch02_pitch_observation.dart';
import 'package:lelexue_physics/ch02_pitch_observation_page.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart';

String _source() =>
    File('assets/pep/g8a/data/ch02-pitch-observation.json').readAsStringSync();

List<PitchScenario> _loadData() => parsePitchScenarios(_source());

void main() {
  group('观测数据与纯逻辑', () {
    test('数据文件可解析：5 题，答案由数据推出', () {
      final s = _loadData();
      expect(s.length, 5);
      expect(s[0].correctPrediction, PitchPrediction.higher);
      expect(s[1].correctPrediction, PitchPrediction.higher);
      expect(s[2].correctPrediction, PitchPrediction.lower);
      expect(s[3].correctPrediction, PitchPrediction.lower);
      expect(s[4].correctPrediction, PitchPrediction.same);
      expect(s[0].isPredictionCorrect(PitchPrediction.higher), isTrue);
      expect(s[0].isPredictionCorrect(PitchPrediction.lower), isFalse);
      expect(s[4].isPredictionCorrect(PitchPrediction.same), isTrue);
    });

    test('档位与振动次数对应，越界报错', () {
      final s = _loadData().first;
      expect(s.cyclesForLevel(1), 1);
      expect(s.cyclesForLevel(5), 5);
      expect(() => s.cyclesForLevel(0), throwsRangeError);
      expect(() => s.cyclesForLevel(6), throwsRangeError);
    });

    test('波形采样点数量正确，取值在 [-1, 1]', () {
      final pts = wavePoints(cycles: 3, samples: 60);
      expect(pts.length, 60);
      expect(pts.every((v) => v >= -1.0000001 && v <= 1.0000001), isTrue);
      expect(pts.first.abs() < 1e-9, isTrue);
    });

    test('振动次数越多，波形过零点越多', () {
      int zeroCrossings(List<double> ys) {
        var n = 0;
        for (var i = 1; i < ys.length; i++) {
          if ((ys[i - 1] < 0) != (ys[i] < 0)) n++;
        }
        return n;
      }

      expect(
        zeroCrossings(wavePoints(cycles: 5)),
        greaterThan(zeroCrossings(wavePoints(cycles: 1))),
      );
    });

    test('对照结论区分预测正确与错误，并含数据数值', () {
      final s = _loadData().first;
      final ui =
          (jsonDecode(
                File(
                  'assets/pep/g8a/data/ch02-pitch-observation.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>)['ui']
          as Map<String, dynamic>;
      expect(s.conclusion(PitchPrediction.higher, ui), contains('预测正确'));
      expect(s.conclusion(PitchPrediction.lower, ui), contains('不一致'));
      expect(s.conclusion(PitchPrediction.lower, ui), contains('1 次变为 5 次'));
      expect(s.conclusion(PitchPrediction.lower, ui), contains('音调变高'));
    });

    test('格式错误会被拒绝', () {
      expect(
        () => parsePitchScenarios('[]'),
        throwsA(isA<PitchObservationFormatException>()),
      );
      expect(
        () => parsePitchScenarios('{"scenarios":[]}'),
        throwsA(isA<PitchObservationFormatException>()),
      );
      PitchScenario make(List<PitchTrial> t) => PitchScenario(
        id: 'x',
        prompt: 'p',
        conditionLabel: 'c',
        followUp: 'f',
        trials: t,
      );
      expect(
        () => make(const [PitchTrial(level: 1, cycles: 1)]),
        throwsA(isA<PitchObservationFormatException>()),
      );
      expect(
        () => make(const [
          PitchTrial(level: 1, cycles: 1),
          PitchTrial(level: 2, cycles: 4),
          PitchTrial(level: 3, cycles: 2),
        ]),
        throwsA(isA<PitchObservationFormatException>()),
      );
      expect(
        () => make(const [
          PitchTrial(level: 2, cycles: 1),
          PitchTrial(level: 2, cycles: 2),
        ]),
        throwsA(isA<PitchObservationFormatException>()),
      );
    });
  });

  group('观测关页面', () {
    testWidgets('入口可进入观测关', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: buildSubjectEntry(
            expandPractice: true,
            userId: UserId('test-student'),
            storage: unlockedPhysicsStorage(UserId('test-student')),
            subject: SubjectCode.physics,
            learnData: Future.value(const {}),
            onExit: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.textContaining('第二章 观测'), 200);
      await tester.ensureVisible(find.textContaining('第二章 观测'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('第二章 观测'));
      await tester.pumpAndSettle();
      expect(find.byType(Ch02PitchObservationPage), findsOneWidget);
    });

    testWidgets('未预测前不能调节', (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: Ch02PitchObservationPage(source: _source())),
      );
      expect(find.byKey(const Key('pitch-slider')), findsNothing);
    });

    testWidgets('页面固定文案来自数据 ui 块', (tester) async {
      final ui =
          (jsonDecode(_source()) as Map<String, dynamic>)['ui']
              as Map<String, dynamic>;
      await tester.pumpWidget(
        MaterialApp(home: Ch02PitchObservationPage(source: _source())),
      );
      expect(find.byTooltip(ui['storyButton'] as String), findsOneWidget);
      expect(find.text('第 1 / 5 题'), findsOneWidget);
      final custom = _source().replaceAll('看回声故事', '换一句文案');
      await tester.pumpWidget(
        MaterialApp(
          home: Ch02PitchObservationPage(
            key: const ValueKey('custom'),
            source: custom,
          ),
        ),
      );
      expect(find.byTooltip('换一句文案'), findsOneWidget);
    });

    testWidgets('数据读取失败或缺少 ui 块时显示兜底提示', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Ch02PitchObservationPage(
            loader: () => Future.error(Exception('boom')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('关卡数据读取失败，请稍后再试。'), findsOneWidget);
      await tester.pumpWidget(
        MaterialApp(
          home: Ch02PitchObservationPage(
            key: const ValueKey('no-ui'),
            loader: () => Future.value('{"scenarios":[]}'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('关卡数据读取失败，请稍后再试。'), findsOneWidget);
    });

    testWidgets('预测错误给出追问，只能预测一次', (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: Ch02PitchObservationPage(source: _source())),
      );
      await tester.tap(find.byKey(const Key('pitch-predict-lower')));
      await tester.pump();
      expect(find.textContaining('预测已记下'), findsOneWidget);
      expect(find.byKey(const Key('pitch-slider')), findsOneWidget);

      await tester.tap(find.byKey(const Key('pitch-predict-higher')));
      await tester.pump();
      expect(find.text('你的预测：变低。'), findsOneWidget);
    });

    testWidgets('至少调节两个档位才能对照；5 题全对后给出总结', (tester) async {
      final all = _loadData();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(home: Ch02PitchObservationPage(source: _source())),
      );
      for (var i = 0; i < all.length; i++) {
        final s = all[i];
        await tester.tap(
          find.byKey(Key('pitch-predict-${s.correctPrediction.name}')),
        );
        await tester.pump();

        final compare = find.byKey(const Key('pitch-compare'));
        expect(tester.widget<LxButton>(compare).onPressed, isNull);
        final slider = tester.widget<Slider>(
          find.byKey(const Key('pitch-slider')),
        );
        slider.onChanged!(s.minLevel.toDouble());
        await tester.pump();
        // 只调档位不拨动：仍不能对照（PH-IN-163）
        expect(tester.widget<LxButton>(compare).onPressed, isNull);
        await tester.tap(find.byKey(const Key('pitch-pluck')));
        await tester.pump();
        expect(tester.widget<LxButton>(compare).onPressed, isNull);
        tester.widget<Slider>(find.byKey(const Key('pitch-slider'))).onChanged!(
          s.maxLevel.toDouble(),
        );
        await tester.pump();
        await tester.tap(find.byKey(const Key('pitch-pluck')));
        await tester.pump(const Duration(milliseconds: 600));
        // 拨动中途振动条已偏离静止位置，随后停下
        await tester.pumpAndSettle();
        expect(tester.widget<LxButton>(compare).onPressed, isNotNull);

        await tester.ensureVisible(compare);
        await tester.pumpAndSettle();
        await tester.tap(compare);
        await tester.pump();
        expect(find.textContaining('预测正确'), findsWidgets);
        await tester.ensureVisible(find.byKey(const Key('pitch-next')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('pitch-next')));
        await tester.pump();
      }
      expect(find.textContaining('5 / 5'), findsWidgets);
      // PH-IN-83：走到结算页能看到乐乐、星级、下一步
      expect(find.byKey(const Key('ch2p-settlement')), findsOneWidget);
      expect(find.byType(SettlementPanel), findsOneWidget);
      expect(find.text('下一步'), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/ph_in_83_pitch_settlement.png'),
      );
    });
  });
}
