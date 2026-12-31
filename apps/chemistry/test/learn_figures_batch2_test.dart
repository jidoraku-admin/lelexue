// 第二批配图：燃烧对比（木炭、硫、铁丝 × 空气、氧气）。
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/slices/learn/figures/figures_u1_3.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u01/fig_u01_l2_dispense.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u01/fig_u01_l2_s6.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u01/fig_u01_l2_s7.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u02/fig_u02_l2_burn.dart';

void main() {
  test('燃烧现象文字与课本一致，氧气里比空气里剧烈', () {
    expect(burnPhenomenon(BurnSubstance.sulfur, false), contains('淡蓝'));
    expect(burnPhenomenon(BurnSubstance.sulfur, true), contains('蓝紫'));
    expect(burnPhenomenon(BurnSubstance.iron, false), contains('不能燃烧'));
    expect(burnPhenomenon(BurnSubstance.iron, true), contains('火星四射'));
    expect(burnPhenomenon(BurnSubstance.charcoal, true), contains('白光'));
  });

  test('登记在 u02.l2 的 3、4、5 屏', () {
    for (final k in ['u02.l2#3', 'u02.l2#4', 'u02.l2#5']) {
      expect(kFiguresU1to3.containsKey(k), isTrue, reason: k);
    }
  });

  testWidgets('点选物质与气体，标签选中状态跟着变，说明文字更新', (t) async {
    t.view.physicalSize = const Size(420, 380);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(home: Scaffold(body: BurnCompareFigure())),
    );
    expect(find.textContaining('微弱的淡蓝色火焰'), findsOneWidget);
    await t.tap(find.text('氧气'));
    await t.pump();
    expect(find.textContaining('蓝紫色'), findsWidgets);
    await t.tap(find.text('铁丝'));
    await t.pump();
    expect(find.textContaining('火星四射'), findsOneWidget);
    final chips = t.widgetList<ChoiceChip>(find.byType(ChoiceChip)).toList();
    expect(chips.map((c) => c.selected).toList(), [
      false,
      false,
      true,
      false,
      true,
    ]);
  });

  testWidgets('木炭在氧气里才出现「倒石灰水」，点后说明石灰水变浑浊', (t) async {
    t.view.physicalSize = const Size(420, 380);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BurnCompareFigure(initial: BurnSubstance.charcoal),
        ),
      ),
    );
    expect(find.text('倒石灰水'), findsNothing);
    await t.tap(find.text('氧气'));
    await t.pump();
    await t.tap(find.text('倒石灰水'));
    await t.pump();
    expect(find.textContaining('石灰水变浑浊'), findsWidgets);
    await t.tap(find.text('空气'));
    await t.pump();
    expect(find.text('倒石灰水'), findsNothing);
  });

  testWidgets('气密性：三步依次点选，说明文字对应', (t) async {
    t.view.physicalSize = const Size(420, 380);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(home: Scaffold(body: TightnessFigure())),
    );
    expect(find.textContaining('先不动'), findsOneWidget);
    await t.tap(find.text('手握试管'));
    await t.pump();
    expect(find.textContaining('有气泡冒出'), findsOneWidget);
    await t.tap(find.text('松开手'));
    await t.pump();
    expect(find.textContaining('水柱'), findsOneWidget);
    final chips = t.widgetList<ChoiceChip>(find.byType(ChoiceChip)).toList();
    expect(chips.map((c) => c.selected).toList(), [false, false, true]);
  });

  test('酒精灯：两对三错，对错标记与说明一致，并登记在 u01.l2 第 6 屏', () {
    expect(kFiguresU1to3.containsKey('u01.l2#6'), isTrue);
    expect(LampCase.values.where(lampIsRight).length, 2);
    for (final c in LampCase.values) {
      expect(lampCaption(c).startsWith(lampIsRight(c) ? '对' : '错'), isTrue);
    }
    expect(lampCaption(LampCase.otherLamp), isNot(contains('课本只有文字')));
    expect(lampCaption(LampCase.addAlcohol), contains('课本只有文字'));
    expect(lampCaption(LampCase.blow), contains('课本只有文字'));
  });

  testWidgets('酒精灯：点选五种做法，说明文字跟着变', (t) async {
    t.view.physicalSize = const Size(420, 520);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(home: Scaffold(body: AlcoholLampFigure())),
    );
    expect(find.textContaining('用火柴点燃酒精灯'), findsWidgets);
    await t.tap(find.textContaining('用嘴吹灭'));
    await t.pump();
    expect(find.textContaining('要用灯帽盖灭'), findsOneWidget);
    await t.tap(find.textContaining('用另一盏灯引燃'));
    await t.pump();
    expect(find.textContaining('酒精会洒出着火'), findsOneWidget);
  });

  test('取药三屏登记在 u01.l2 的 14、15、16，说明与课本一致', () {
    for (final k in ['u01.l2#14', 'u01.l2#15', 'u01.l2#16']) {
      expect(kFiguresU1to3.containsKey(k), isTrue, reason: k);
    }
    expect(solidCaption(SolidTool.tweezers, 0), contains('试管横放'));
    expect(solidCaption(SolidTool.spoon, 0), contains('药匙'));
    expect(solidCaption(SolidTool.paper, 0), contains('纸槽'));
    expect(solidCaption(SolidTool.tweezers, .7), contains('慢慢竖起'));
    expect(solidCaption(SolidTool.tweezers, 1), contains('药品留在试管底部'));
    expect(liquidCaption(0), allOf(contains('瓶塞倒放'), contains('标签朝向手心')));
    expect(liquidCaption(0), contains('瓶口紧挨试管口'));
    expect(dropperCaption(DropperStage.draw), contains('先捏紧胶帽'));
    expect(dropperCaption(DropperStage.drip), contains('悬空'));
  });

  testWidgets('取药：拖动进度与点选工具，说明文字跟着变', (t) async {
    t.view.physicalSize = const Size(420, 560);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(home: Scaffold(body: SolidDispenseFigure())),
    );
    expect(find.textContaining('用镊子夹一块固体'), findsOneWidget);
    await t.tap(find.text('粉末：纸槽'));
    await t.pump();
    expect(find.textContaining('用纸槽盛粉末'), findsOneWidget);
    await t.drag(find.byType(Slider), const Offset(400, 0));
    await t.pump();
    expect(find.textContaining('药品留在试管底部'), findsOneWidget);
    await t.pumpWidget(
      const MaterialApp(home: Scaffold(body: DropperFigure())),
    );
    await t.tap(find.text('滴加'));
    await t.pump();
    expect(find.textContaining('竖直悬空'), findsOneWidget);
  });
}
