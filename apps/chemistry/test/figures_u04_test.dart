import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/slices/learn/figures/figures_u4_7.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u04/electrolysis_model.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('电解水：负极氢气体积是正极氧气的 2 倍，不会超出管子', () {
    for (final t in [0.0, .3, .5, 1.0, 1.5, -1.0]) {
      final h = hydrogenVolume(t);
      final o = oxygenVolume(t);
      expect(h, inInclusiveRange(0, kTubeCapacity));
      expect(h, closeTo(o * 2, 1e-9));
    }
    expect(hydrogenVolume(0), 0);
    expect(hydrogenVolume(1), 7);
    // 水面始终在电极（管底 22% 处）以上：气体最多占管子的 70%
    expect(hydrogenVolume(1) / kTubeCapacity, lessThanOrEqualTo(.7));
  });

  test('电解水说明：没通电不露结论，通电后才有体积比和检验结果', () {
    expect(electrolysisNote(0, ElectrolysisTest.none), isNot(contains('氢气')));
    expect(electrolysisNote(.5, ElectrolysisTest.none), contains('2∶1'));
    expect(electrolysisNote(.5, ElectrolysisTest.negative), contains('氢气'));
    expect(electrolysisNote(.5, ElectrolysisTest.positive), contains('氧气'));
  });

  testWidgets('u04 配图能构建；电解水拖滑块后可检验两管气体', (t) async {
    t.view.physicalSize = const Size(1000, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Future<void> pump(Widget w) => t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: w)),
      ),
    );
    for (final k in kFiguresU4to7.keys.where((k) => k.startsWith('u04.'))) {
      await pump(Builder(builder: kFiguresU4to7[k]!));
      expect(t.takeException(), isNull, reason: k);
    }
    await pump(Builder(builder: kFiguresU4to7['u04.l2#2']!));
    expect(find.textContaining('还装满水'), findsNothing);
    await t.drag(find.byType(Slider), const Offset(900, 0));
    await t.pump();
    await t.tap(find.byKey(const Key('elec-test-1')));
    await t.pump();
    expect(find.textContaining('淡蓝色'), findsOneWidget);
    await t.tap(find.byKey(const Key('elec-test-2')));
    await t.pump();
    expect(find.textContaining('燃得更旺'), findsOneWidget);
    // 滑回 0 时检验状态清除，说明回到初始
    await t.drag(find.byType(Slider), const Offset(-1200, 0));
    await t.pump();
    expect(find.textContaining('接通直流电源前'), findsOneWidget);
  });
}
