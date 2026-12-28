import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch04_straight_light_observation.dart';
import 'package:lelexue_physics/ch04_straight_light_observation_page.dart';
import 'package:lelexue_physics/ch04_straight_light_series_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'support/settlement_expect.dart';

void main() {
  final scenarios = parseLightScenarios(
    File('assets/pep/g8a/data/ch04-straight-light-observation.json')
        .readAsStringSync(),
  );

  final ui =
      (jsonDecode(
            File('assets/pep/g8a/data/ch04-straight-light-observation.json')
                .readAsStringSync(),
          ) as Map<String, dynamic>)['ui']
          as Map<String, dynamic>;

  test('5 道小题，孔位合法，出现与不出现都有', () {
    expect(scenarios.length, 5);
    for (final s in scenarios) {
      expect(s.holes.length, 3);
      expect(s.holes.every((h) => h >= 0 && h < holeLevels), isTrue);
    }
    expect(scenarios.any((s) => s.spotAppears), isTrue);
    expect(scenarios.any((s) => !s.spotAppears), isTrue);
  });

  test('结果由孔位推出，调节中间挡板可改变结果', () {
    expect(scenarios[0].spotAppears, isTrue);
    expect(scenarios[1].spotAppears, isFalse);
    expect(scenarios[1].spotAppearsWithMiddleAt(2), isTrue);
    expect(scenarios[0].spotAppearsWithMiddleAt(0), isFalse);
    expect(() => scenarios[0].spotAppearsWithMiddleAt(5), throwsRangeError);
  });

  test('判定、对照条件与结论', () {
    expect(
      isSpotPredictionCorrect(SpotPrediction.appears, scenarios[0]),
      isTrue,
    );
    expect(
      isSpotPredictionCorrect(SpotPrediction.appears, scenarios[1]),
      isFalse,
    );
    expect(canCompare({1}), isFalse);
    expect(canCompare({1, 2}), isTrue);
    expect(
      lightConclusion(SpotPrediction.appears, scenarios[1], ui),
      contains('想一想'),
    );
  });

  testWidgets('先预测、调节 2 档后才能对照', (tester) async {
    // 页面顶部加了光路图（PH-IN-111），测试屏加高以免按钮落在屏外。
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Ch04StraightLightObservationPage(scenario: scenarios[1], ui: ui),
      ),
    );
    expect(find.byKey(const Key('light-level-0')), findsNothing);
    await tester.tap(find.byKey(const Key('light-predict-none')));
    await tester.pump();
    var btn = tester.widget<LxButton>(
      find.byKey(const Key('light-compare')),
    );
    expect(btn.onPressed, isNull);
    await tester.tap(find.byKey(const Key('light-level-2')));
    await tester.pump();
    btn = tester.widget<LxButton>(find.byKey(const Key('light-compare')));
    expect(btn.onPressed, isNull);
    await tester.tap(find.byKey(const Key('light-level-3')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('light-compare')));
    await tester.pump();
    expect(find.textContaining('预测正确'), findsOneWidget);
    // 对照时复述自己试过的孔位（第 3 档有光斑、第 4 档被挡住），再给题目原来孔位的结论（PH-IN-173）。
    expect(find.textContaining('你试过的孔位'), findsOneWidget);
    expect(find.textContaining('第 3 档有光斑'), findsOneWidget);
    expect(find.textContaining('题目原来的孔位'), findsOneWidget);
  });

  test('星级：5 题答对 ≥4 得 1★', () {
    expect(lightStars(5, 5), 1);
    expect(lightStars(4, 5), 1);
    expect(lightStars(3, 5), 0);
  });

  testWidgets('整关 5 题全对得 1★', (tester) async {
    final src = File('assets/pep/g8a/data/ch04-straight-light-observation.json')
        .readAsStringSync();
    await tester.pumpWidget(
      MaterialApp(home: Ch04StraightLightSeriesPage(source: src)),
    );
    for (final sc in scenarios) {
      await tester.tap(
        find.byKey(Key('light-predict-${sc.spotAppears ? 'appears' : 'none'}')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('light-level-0')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('light-level-1')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('light-compare')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('light-series-next')));
      await tester.pump();
    }
    expect(find.text('答对 5 / 5 题'), findsOneWidget);
    expectSettlementShown();
  });

  testWidgets('读取失败时显示非空失败提示', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Ch04StraightLightSeriesPage(
          loader: () async => throw Exception('读取失败'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('关卡数据读取失败，请稍后再试。'), findsOneWidget);
  });

  testWidgets('数据缺少 ui 块时显示失败提示而不是抛异常', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Ch04StraightLightSeriesPage(
          loader: () async => '{"scenarios": []}',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('关卡数据读取失败，请稍后再试。'), findsOneWidget);
  });
}
