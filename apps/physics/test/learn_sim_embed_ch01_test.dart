import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_ch01.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:material_ui/material_ui.dart';

// 逐课走查 A1：第一章前三课学页互动与本课知识点对应。
void main() {
  test('读数、参照物、速度比较的判语', () {
    expect(rulerReadout(lengthMm: 32, startCm: 0), contains('3.2 cm'));
    expect(rulerReadout(lengthMm: 32, startCm: 1), contains('4.2 cm − 1.0 cm = 3.2 cm'));
    expect(frameVerdict(0), contains('运动'));
    expect(frameVerdict(1), contains('静止'));
    expect(speedCaseVerdict(0), contains('红车快'));
    expect(speedCaseVerdict(1), contains('红车快'));
    expect(speedCaseVerdict(2), contains('红车 v = 90 m ÷ 15 s = 6 m/s'));
    expect(speedCaseVerdict(2), contains('蓝车 v = 100 m ÷ 20 s = 5 m/s'));
  });

  Future<void> open(WidgetTester t, String id) async {
    rootBundle.clear();
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: Scaffold(body: buildLearnSim(id))));
    for (var i = 0; i < 25; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(find.byKey(Key('learn-sim-$id')), findsOneWidget);
  }

  testWidgets('1.1 量一量：换左端位置，读数要减去起点', (t) async {
    await open(t, 'ch01_ruler');
    String r() => (t.widget(find.byKey(const Key('ruler-readout'))) as Text).data!;
    expect(r(), contains('零刻线'));
    await t.tap(find.byKey(const Key('ruler-start-1')));
    await t.pump();
    expect(r(), contains('1.0 cm'));
    expect(find.byKey(const Key('ruler-canvas')), findsOneWidget);
  });

  testWidgets('1.2 换参照物：同一个人，结论随参照物变', (t) async {
    await open(t, 'ch01_frame');
    String r() => (t.widget(find.byKey(const Key('frame-readout'))) as Text).data!;
    expect(r(), contains('运动的'));
    await t.tap(find.byKey(const Key('frame-ref-1')));
    await t.pump();
    expect(r(), contains('静止'));
  });

  testWidgets('1.3 比快慢：先猜后看结果', (t) async {
    await open(t, 'ch01_speed_compare');
    expect(find.byKey(const Key('speed-readout')), findsNothing);
    await t.tap(find.byKey(const Key('speed-show')));
    await t.pump();
    expect(find.byKey(const Key('speed-readout')), findsOneWidget);
    await t.tap(find.byKey(const Key('speed-case-2')));
    await t.pump();
    expect(find.byKey(const Key('speed-readout')), findsNothing);
  });
}
