import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/slices/learn/figures/figures_u4_7.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u06/co2_demos.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u06/co2_test_figure.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u06/gas_prep_model.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('倒二氧化碳：低处蜡烛先熄灭', () {
    expect(candlesLit(0), (low: true, high: true));
    expect(candlesLit(.5), (low: false, high: true));
    expect(candlesLit(.9), (low: false, high: false));
  });

  test('二氧化碳检验：石灰水变白、石蕊变红', () {
    expect(reagentColor(Co2Reagent.limewater, 1), const Color(0xFFF3F3EE));
    expect(reagentColor(Co2Reagent.litmus, 1), const Color(0xFFE53935));
    expect(reagentResult(Co2Reagent.limewater, 1), contains('浑浊'));
    expect(reagentResult(Co2Reagent.litmus, 1), contains('变红'));
  });

  test('收集方法：按密度与溶解性判断', () {
    expect(gasCo2.validCollectors, {Collector.upAir});
    expect(gasO2.validCollectors, {Collector.water, Collector.upAir});
    expect(gasH2.validCollectors, {Collector.water, Collector.downAir});
    expect(collectorVerdict(gasCo2, Collector.water), contains('不行'));
    expect(collectorVerdict(gasH2, Collector.upAir), contains('不行'));
    expect(gasO2Heat.generator, Generator.solidSolidHeat);
    expect(gasCo2.generator, Generator.solidLiquidCold);
  });

  Future<void> pump(WidgetTester t, Widget w) async {
    t.view.physicalSize = const Size(900, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: w))));
  }

  testWidgets('u06 配图能构建并响应操作', (t) async {
    for (final k in kFiguresU4to7.keys.where((k) => k.startsWith('u06.'))) {
      await pump(t, Builder(builder: kFiguresU4to7[k]!));
      expect(t.takeException(), isNull, reason: k);
    }
    await pump(t, Builder(builder: kFiguresU4to7['u06.l3#3']!));
    await t.tap(find.byKey(const Key('gas-col-2')));
    await t.pump();
    expect(find.textContaining('能溶于水，不能用排水法'), findsOneWidget);
    await pump(t, Builder(builder: kFiguresU4to7['u06.a3#2']!));
    await t.tap(find.byKey(const Key('gas-funnel-1')));
    await t.pump();
    expect(find.textContaining('会从漏斗跑掉'), findsOneWidget);
  });
}

