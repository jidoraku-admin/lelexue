import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/chinese_unit1_adapter.dart';
import 'package:lelexue_chinese/ui/falling_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';

ChineseUnitData loadData() => ChineseUnitData.fromJson(
      jsonDecode(File('assets/data/chinese-unit1.json').readAsStringSync())
          as Map<String, dynamic>,
    );

void main() {
  late List<GameAnswer> answers;
  late FallingChoiceConfig cfg;

  Future<void> pump(WidgetTester tester, {int lives = 3}) async {
    answers = [];
    final data = loadData();
    final base = buildFallingConfig(data, answers.add);
    cfg = FallingChoiceConfig(
      onAnswer: answers.add,
      targets: base.targets,
      distractors: base.distractors,
      lives: lives,
    );
    await tester.pumpWidget(MaterialApp(
      home: FallingPage(
        config: cfg,
        question: data.fallingQuestion,
        fallDuration: const Duration(seconds: 2),
        random: Random(1),
      ),
    ));
  }

  Finder falling() => find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey &&
            (w.key as ValueKey).value.toString().startsWith('fall-'),
      );

  String currentId(WidgetTester tester) =>
      (tester.widget(falling()).key as ValueKey).value
          .toString()
          .substring('fall-'.length);

  testWidgets('点中全部目标、放过干扰项：胜利，答对上报', (tester) async {
    await pump(tester);
    final targetIds = cfg.targets.map((t) => t.id).toSet();
    for (var i = 0; i < 30 && falling().evaluate().isNotEmpty; i++) {
      if (targetIds.contains(currentId(tester))) {
        await tester.tap(falling());
        await tester.pump();
      } else {
        await tester.pump(const Duration(seconds: 3));
      }
    }
    expect(find.text('全部接住，太棒了！'), findsOneWidget);
    expect(answers.where((a) => a.correct).length, cfg.targets.length);
  });

  testWidgets('误接干扰项扣生命并上报错误', (tester) async {
    await pump(tester);
    final distractorIds = cfg.distractors.map((d) => d.id).toSet();
    for (var i = 0; i < 30 && falling().evaluate().isNotEmpty; i++) {
      if (distractorIds.contains(currentId(tester))) {
        await tester.tap(falling());
        await tester.pump();
        break;
      }
      await tester.tap(falling());
      await tester.pump();
    }
    expect(answers.where((a) => !a.correct).length, 1);
    expect(find.textContaining('生命 2'), findsOneWidget);
  });

  testWidgets('目标落地未接住算漏接，生命耗尽结束并可重玩', (tester) async {
    await pump(tester, lives: 1);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(seconds: 3));
    }
    expect(find.text('这一轮结束了，再来一次吧'), findsOneWidget);
    expect(answers.any((a) => !a.correct), isTrue);
    await tester.tap(find.byKey(const ValueKey('falling-restart')));
    await tester.pump();
    expect(find.byKey(const ValueKey('falling-restart')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
