import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch03_melting_observation.dart';
import 'package:lelexue_physics/ch03_melting_observation_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final curves = parseMeltCurves(
    File('assets/data/ch03-melting-observation.json').readAsStringSync(),
  );

  test('趋势与熔点由数据推出', () {
    expect(curves[0].trend, MeltTrend.plateau);
    expect(curves[0].plateau, [3, 6]);
    expect(curves[0].meltingPoint, 48);
    expect(curves[1].trend, MeltTrend.rising);
    expect(curves[1].plateau, isNull);
    expect(curves[2].meltingPoint, 48);
  });

  test('状态标签与判定', () {
    expect(stateLabel(curves[0], 1), '固');
    expect(stateLabel(curves[0], 4), '固液共存');
    expect(stateLabel(curves[0], 9), '液');
    expect(isMeltPredictionCorrect(MeltTrend.plateau, curves[0]), isTrue);
    expect(isMeltPredictionCorrect(MeltTrend.rising, curves[0]), isFalse);
    expect(meltConclusion(MeltTrend.rising, curves[0]), contains('48'));
  });

  testWidgets('先预测、看完曲线才能对照', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: Ch03MeltingObservationPage(curve: curves[0])),
    );
    expect(find.byKey(const Key('melt-step')), findsNothing);
    await tester.tap(find.byKey(const Key('melt-predict-plateau')));
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.byKey(const Key('melt-step')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('melt-compare')));
    await tester.pump();
    expect(find.textContaining('预测正确'), findsOneWidget);
    expect(find.text('平台段：温度不变'), findsOneWidget);
  });
}
