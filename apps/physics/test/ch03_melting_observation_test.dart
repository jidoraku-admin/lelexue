import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch03_melting_observation.dart';
import 'package:lelexue_physics/ch03_melting_observation_page.dart';
import 'package:lelexue_physics/ch03_melting_series_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'support/settlement_expect.dart';

void main() {
  final curves = parseMeltCurves(
    File('assets/pep/g8a/data/ch03-melting-observation.json')
        .readAsStringSync(),
  );

  final ui =
      (jsonDecode(
            File('assets/pep/g8a/data/ch03-melting-observation.json')
                .readAsStringSync(),
          ) as Map<String, dynamic>)['ui']
          as Map<String, dynamic>;

  test('趋势与熔点由数据推出', () {
    expect(curves[0].trend, MeltTrend.plateau);
    expect(curves[0].plateau, [3, 6]);
    expect(curves[0].meltingPoint, 48);
    expect(curves[1].trend, MeltTrend.rising);
    expect(curves[1].plateau, isNull);
    expect(curves[2].meltingPoint, 48);
  });

  test('状态标签与判定', () {
    expect(stateLabel(curves[0], 1, ui), '固');
    expect(stateLabel(curves[0], 4, ui), '固液共存');
    expect(stateLabel(curves[0], 9, ui), '液');
    expect(isMeltPredictionCorrect(MeltTrend.plateau, curves[0]), isTrue);
    expect(isMeltPredictionCorrect(MeltTrend.rising, curves[0]), isFalse);
    expect(meltConclusion(MeltTrend.rising, curves[0], ui), contains('48'));
  });

  final src = File('assets/pep/g8a/data/ch03-melting-observation.json')
      .readAsStringSync();
  final qs = parseMeltQuestions(src);

  test('选择题答案与曲线数据一致', () {
    // PH-IN-9：三/2 观按课补题，题数不少于 3。
    expect(qs.length, 3);
    final fp = qs[2];
    expect(
      fp.options[fp.correctIndex],
      '${curves[fp.curveIndex].meltingPoint} ℃',
    );
    final mp = qs[0];
    expect(
      mp.options[mp.correctIndex],
      '${curves[mp.curveIndex].meltingPoint} ℃',
    );
    final kind = qs[1];
    expect(curves[kind.curveIndex].kind, 'amorphous');
    expect(kind.options[kind.correctIndex], '非晶体');
  });

  test('凝固曲线状态标签先液后固；星级', () {
    expect(stateLabel(curves[2], 1, ui), '液');
    expect(stateLabel(curves[2], 5, ui), '固液共存');
    expect(stateLabel(curves[2], 9, ui), '固');
    expect(meltStars(4, 5), 2);
    expect(meltStars(3, 5), 1);
    expect(meltStars(0, 5), 0);
  });

  testWidgets('整关 6 题全对得 2★', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: Ch03MeltingSeriesPage(source: src)),
    );
    for (final a in ['plateau', 'rising', 'plateau']) {
      await tester.tap(find.byKey(Key('melt-predict-$a')));
      await tester.pump();
      for (var i = 0; i < 10; i++) {
        await tester.tap(find.byKey(const Key('melt-record')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('melt-step')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const Key('melt-record')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('melt-compare')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('melt-compare')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('melt-series-next')));
      await tester.pump();
    }
    for (final q in qs) {
      await tester.tap(find.byKey(Key('melt-q-option-${q.correctIndex}')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('melt-series-next')));
      await tester.pump();
    }
    expect(find.text('答对 6 / 6 题'), findsOneWidget);
    expectSettlementShown();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_83_melting_settlement.png'),
    );
  });

  testWidgets('读取失败或缺少 ui 块时显示兜底提示', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Ch03MeltingSeriesPage(loader: () async => throw Exception('x')),
      ),
    );
    await tester.pump();
    expect(find.text('关卡数据读取失败，请稍后再试。'), findsOneWidget);
    final noUi = jsonDecode(src) as Map<String, dynamic>..remove('ui');
    await tester.pumpWidget(
      MaterialApp(
        home: Ch03MeltingSeriesPage(
          key: const Key('no-ui'),
          loader: () async => jsonEncode(noUi),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('关卡数据读取失败，请稍后再试。'), findsOneWidget);
  });

  testWidgets('必须自己读数并描点才能继续加热、才能对照（PH-IN-171）', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Ch03MeltingObservationPage(curve: curves[0], ui: ui),
      ),
    );
    await tester.tap(find.byKey(const Key('melt-predict-plateau')));
    await tester.pump();
    LxButton btn(String k) => tester.widget<LxButton>(find.byKey(Key(k)));
    expect(btn('melt-step').onPressed, isNull, reason: '没描点不能加热下一分钟');
    await tester.tap(find.byKey(const Key('melt-record')));
    await tester.pump();
    expect(btn('melt-step').onPressed, isNotNull);
    expect(btn('melt-record').onPressed, isNull, reason: '同一分钟不重复描点');
    await tester.tap(find.byKey(const Key('melt-step')));
    await tester.pump();
    expect(btn('melt-step').onPressed, isNull);
    expect(btn('melt-compare').onPressed, isNull);
  });

  testWidgets('先预测、看完曲线才能对照', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Ch03MeltingObservationPage(curve: curves[0], ui: ui),
      ),
    );
    expect(find.byKey(const Key('melt-step')), findsNothing);
    await tester.tap(find.byKey(const Key('melt-predict-plateau')));
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.byKey(const Key('melt-record')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('melt-step')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('melt-record')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('melt-compare')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('melt-compare')));
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -250));
    await tester.pumpAndSettle();
    expect(find.textContaining('预测正确'), findsOneWidget);
    expect(find.text('平台段：温度不变'), findsOneWidget);
  });

  testWidgets('PH-IN-83：单独观测关对照后能看到乐乐、星级、下一步', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Ch03MeltingObservationPage(curve: curves[0], ui: ui),
      ),
    );
    await tester.tap(find.byKey(const Key('melt-predict-plateau')));
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.byKey(const Key('melt-record')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('melt-step')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('melt-record')));
    await tester.pump();
    expect(find.byKey(const Key('melt-settlement')), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('melt-compare')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('melt-compare')));
    await tester.pump();
    expect(find.byKey(const Key('melt-settlement')), findsOneWidget);
    expectSettlementShown();
    expect(find.text('下一步'), findsOneWidget);
  });
}
