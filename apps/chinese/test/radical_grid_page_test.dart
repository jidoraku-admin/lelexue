// CH-61-a：找字（静止排格，替代下落玩法）测试。
import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/ui/radical_grid_page.dart';
import 'package:lelexue_chinese/ui/learn_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart' show SettlementPanel;

ChineseUnitData loadData() => ChineseUnitData.fromJson(
  jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  late List<GameAnswer> answers;
  late FallingChoiceConfig cfg;
  var completed = 0;

  Future<void> pump(WidgetTester tester, {int lives = 3}) async {
    answers = [];
    completed = 0;
    final data = loadData();
    final base = buildFallingConfig(data, answers.add);
    cfg = FallingChoiceConfig(
      onAnswer: answers.add,
      targets: base.targets,
      distractors: base.distractors,
      lives: lives,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: RadicalGridPage(
          config: cfg,
          question: data.fallingQuestion,
          random: Random(1),
          onComplete: () => completed++,
        ),
      ),
    );
  }

  Finder card(String id) => find.byKey(ValueKey('pick-$id'));

  Offset cardPos(WidgetTester tester, String id) => tester.getTopLeft(card(id));

  testWidgets('全部字同时静止显示，时间流逝位置不变（不追视移动物）', (tester) async {
    await pump(tester);
    final all = [...cfg.targets, ...cfg.distractors];
    for (final item in all) {
      expect(card(item.id), findsOneWidget);
    }
    final before = {for (final i in all) i.id: cardPos(tester, i.id)};
    await tester.pump(const Duration(seconds: 30));
    for (final i in all) {
      expect(cardPos(tester, i.id), before[i.id]);
    }
    // 不限时：等多久都不扣生命、不上报。
    expect(find.textContaining('还可以试 3 次'), findsOneWidget);
    expect(answers, isEmpty);
  });

  testWidgets('点出全部目标字：通关，答对上报，题量与原玩法一致', (tester) async {
    await pump(tester);
    for (final t in cfg.targets) {
      await tester.ensureVisible(card(t.id));
      await tester.tap(card(t.id));
      await tester.pump();
    }
    expect(find.byKey(const ValueKey('pick-settlement')), findsOneWidget);
    expect(find.text('太棒了！'), findsOneWidget);
    expect(answers.where((a) => a.correct).length, cfg.targets.length);
    expect(answers.where((a) => !a.correct), isEmpty);
    expect(completed, 1);
    // CH-139：统一结算页 golden。
    expect(find.byType(SettlementPanel), findsOneWidget);
    await expectLater(
      find.byType(SettlementPanel),
      matchesGoldenFile('goldens/ch139_radical_grid_settlement.png'),
    );
  });

  testWidgets('结算页 360×640：「再玩一组」不被截断，按钮不并排', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(tester);
    for (final t in cfg.targets) {
      await tester.ensureVisible(card(t.id));
      await tester.tap(card(t.id));
      await tester.pump();
    }
    expect(find.byKey(const ValueKey('pick-settlement')), findsOneWidget);
    final label = find.byKey(const ValueKey('settlement-replay'));
    await tester.ensureVisible(label);
    // 小屏不再把「再玩一组」和「回到课」并排（并排时每个按钮只剩半宽，字被截断）。
    final back = find.byKey(const ValueKey('settlement-forward'));
    await tester.ensureVisible(back);
    expect(
      (tester.getCenter(back).dy - tester.getCenter(label).dy).abs(),
      greaterThan(20),
    );
  });

  testWidgets('点错干扰字扣生命并上报错误，同一字不能重复点', (tester) async {
    await pump(tester);
    final d = cfg.distractors.first;
    await tester.ensureVisible(card(d.id));
    await tester.tap(card(d.id));
    await tester.pump();
    expect(answers.where((a) => !a.correct).length, 1);
    expect(find.textContaining('还可以试 2 次'), findsOneWidget);
    // CH-192：点错提示带出一个要找的字，不只说「不是」。
    expect(find.textContaining('要找的字里有「'), findsOneWidget);
    await tester.tap(card(d.id));
    await tester.pump();
    expect(answers.length, 1);
  });

  testWidgets('生命耗尽结束并可重玩，重玩后回到初始值', (tester) async {
    await pump(tester, lives: 1);
    final d = cfg.distractors.first;
    await tester.ensureVisible(card(d.id));
    await tester.tap(card(d.id));
    await tester.pump();
    expect(find.byKey(const ValueKey('pick-settlement')), findsOneWidget);
    expect(find.textContaining('失败'), findsNothing);
    expect(find.textContaining('生命'), findsNothing);
    expect(find.byType(BackToLearnButton), findsOneWidget);
    // 生命耗尽＝没到 1★：固定底栏的主按钮是「再练一组」。
    await tester.tap(find.text('再练一组'));
    await tester.pump();
    expect(find.byKey(const ValueKey('pick-settlement')), findsNothing);
    expect(find.textContaining('还可以试 1 次'), findsOneWidget);
    expect(find.textContaining('已找到 0/'), findsOneWidget);
  });
}
