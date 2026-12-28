import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch03_boiling_observation.dart';
import 'package:lelexue_physics/ch03_boiling_observation_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  late BoilingObservation obs;

  setUpAll(() {
    obs = BoilingObservation.parse(
      File('assets/pep/g8a/data/ch03-boiling-observation.json')
          .readAsStringSync(),
    );
  });

  void tall(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> reachBoiling(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.ensureVisible(find.byKey(const Key('boil-record')));
      await tester.tap(find.byKey(const Key('boil-record')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('boil-next')));
      await tester.tap(find.byKey(const Key('boil-next')));
      await tester.pump();
    }
    // 最后一个点也要自己记下，才能对照
    await tester.ensureVisible(find.byKey(const Key('boil-record')));
    await tester.tap(find.byKey(const Key('boil-record')));
    await tester.pump();
  }

  testWidgets('PH-IN-163：没记下温度不能继续加热；记下后才可前进', (tester) async {
    tall(tester);
    await tester.pumpWidget(
      MaterialApp(home: Ch03BoilingObservationPage(observation: obs)),
    );
    await tester.tap(find.byKey(const Key('boil-predict-constant')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('boil-next')));
    expect(
      tester.widget<LxButton>(find.byKey(const Key('boil-next'))).onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const Key('boil-record')));
    await tester.pump();
    expect(
      tester.widget<LxButton>(find.byKey(const Key('boil-next'))).onPressed,
      isNotNull,
    );
  });

  group('沸腾观测关纯逻辑', () {
    test('数据：11 个点，前 5 分钟升温，之后保持 100 ℃', () {
      expect(obs.points.length, 11);
      expect(obs.points.first.temp, 60);
      expect(obs.plateauStart, 5);
      expect(obs.boilingPoint, 100);
    });

    test('趋势由数据推出：保持不变为对，其余为错', () {
      expect(obs.trend, BoilingPrediction.constant);
      expect(obs.isPredictionCorrect(BoilingPrediction.constant), isTrue);
      expect(obs.isPredictionCorrect(BoilingPrediction.rising), isFalse);
      expect(obs.isPredictionCorrect(BoilingPrediction.falling), isFalse);
    });

    test('改数据则答案随之改变（不写死）', () {
      final rising = BoilingObservation(
        prompt: 'x',
        points: [for (var i = 0; i < 5; i++) (minute: i, temp: 60.0 + i * 8)],
        bubbleBefore: 'a',
        bubbleBoiling: 'b',
        pressureHint: 'c',
        questions: const [],
        texts: obs.texts,
      );
      expect(rising.plateauStart, isNull);
      expect(rising.trend, BoilingPrediction.rising);
      expect(rising.boilingPoint, isNull);
      expect(rising.boilingPointQuestion, throwsStateError);
    });

    test('沸点题正确项来自数据；选项互不相同', () {
      final q = obs.boilingPointQuestion();
      expect(q.options[q.correctIndex], '100 ℃');
      expect(q.options.toSet().length, q.options.length);
    });

    test('小题 3 道，各 4 个互不相同选项', () {
      expect(obs.questions.length, 3);
      for (final q in obs.questions) {
        expect(q.options.length, 4);
        expect(q.options.toSet().length, 4);
        expect(q.judge(q.correctIndex), isTrue);
        expect(q.judge((q.correctIndex + 1) % 4), isFalse);
      }
    });

    test('逐点揭示与沸腾判定', () {
      expect(obs.revealedPoints(0).length, 1);
      expect(obs.revealedPoints(10).length, 11);
      expect(() => obs.revealedPoints(11), throwsRangeError);
      expect(obs.isBoilingAt(4), isFalse);
      expect(obs.isBoilingAt(5), isTrue);
    });
  });

  group('沸腾观测关页面', () {
    testWidgets('预测后不可更改，逐分钟前进到沸腾后才能对照', (tester) async {
      tall(tester);
      await tester.pumpWidget(
        MaterialApp(home: Ch03BoilingObservationPage(observation: obs)),
      );
      expect(find.byKey(const Key('boil-next')), findsNothing);
      await tester.tap(find.byKey(const Key('boil-predict-rising')));
      await tester.pump();
      expect(find.textContaining('预测已记下'), findsOneWidget);
      await tester.tap(find.byKey(const Key('boil-predict-constant')));
      await tester.pump();
      expect(find.text('你的预测：继续升高。'), findsOneWidget);

      final compare = find.byKey(const Key('boil-compare'));
      expect(tester.widget<LxButton>(compare).onPressed, isNull);
      await reachBoiling(tester);
      expect(find.textContaining('温度不变'), findsOneWidget);
      expect(tester.widget<LxButton>(compare).onPressed, isNotNull);

      await tester.ensureVisible(compare);
      await tester.tap(compare);
      await tester.pump();
      expect(find.textContaining('预测与观测不一致'), findsOneWidget);
      expect(find.byKey(const Key('boil-q0-o0')), findsOneWidget);
    });

    testWidgets('小题答错可再选，答对给出确认', (tester) async {
      tall(tester);
      await tester.pumpWidget(
        MaterialApp(home: Ch03BoilingObservationPage(observation: obs)),
      );
      await tester.tap(find.byKey(const Key('boil-predict-constant')));
      await tester.pump();
      await reachBoiling(tester);
      final compare = find.byKey(const Key('boil-compare'));
      await tester.ensureVisible(compare);
      await tester.tap(compare);
      await tester.pump();
      expect(find.textContaining('预测正确'), findsOneWidget);

      final wrong = find.byKey(const Key('boil-q0-o1'));
      await tester.ensureVisible(wrong);
      await tester.tap(wrong);
      await tester.pump();
      expect(find.textContaining('再想想'), findsOneWidget);
      final right = find.byKey(const Key('boil-q0-o0'));
      await tester.ensureVisible(right);
      await tester.tap(right);
      await tester.pump();
      expect(find.text('答对了。'), findsOneWidget);
    });

    testWidgets('PH-IN-83：答完小题走到结算页能看到乐乐、星级、下一步', (tester) async {
      tall(tester);
      await tester.pumpWidget(
        MaterialApp(home: Ch03BoilingObservationPage(observation: obs)),
      );
      await tester.tap(find.byKey(const Key('boil-predict-constant')));
      await tester.pump();
      await reachBoiling(tester);
      final compare = find.byKey(const Key('boil-compare'));
      await tester.ensureVisible(compare);
      await tester.tap(compare);
      await tester.pump();
      expect(find.byKey(const Key('boil-settlement')), findsNothing);
      final bp = obs.boilingPointQuestion();
      final all = [
        bp.correctIndex,
        ...obs.questions.map((q) => q.correctIndex),
      ];
      for (var qi = 0; qi < all.length; qi++) {
        final f = find.byKey(Key('boil-q$qi-o${all[qi]}'));
        await tester.ensureVisible(f);
        await tester.tap(f);
        await tester.pump();
      }
      expect(find.byKey(const Key('boil-settlement')), findsOneWidget);
      expect(find.byType(SettlementPanel), findsOneWidget);
      expect(find.text('下一步'), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/ph_in_83_boiling_settlement.png'),
      );
    });
  });
}
