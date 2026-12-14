// CH-09-b：限时选择测试——限时（下落时长）、漏接/回退（生命）与数值表可配置。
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

  Future<void> pump(
    WidgetTester tester, {
    int lives = 3,
    Duration fall = const Duration(seconds: 2),
  }) async {
    answers = [];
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
        home: FallingPage(
          config: cfg,
          question: data.fallingQuestion,
          fallDuration: fall,
          random: Random(1),
        ),
      ),
    );
  }

  Finder falling() => find.byWidgetPredicate(
    (w) =>
        w.key is ValueKey &&
        (w.key as ValueKey).value.toString().startsWith('fall-'),
  );

  String currentId(WidgetTester tester) =>
      (tester.widget(falling()).key as ValueKey).value.toString().substring(
        'fall-'.length,
      );

  double top(WidgetTester tester) => tester.getTopLeft(falling()).dy;

  testWidgets('限时：下落时长内条目持续下移，时长到点换下一个', (tester) async {
    await pump(tester);
    final first = currentId(tester);
    final y0 = top(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(currentId(tester), first);
    expect(top(tester), greaterThan(y0));
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pump();
    if (falling().evaluate().isNotEmpty) {
      expect(currentId(tester), isNot(first));
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('数值表可配置：下落时长越短，同样时间内越早落地', (tester) async {
    await pump(tester, fall: const Duration(seconds: 1));
    final fast = currentId(tester);
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pump();
    final fastMoved = falling().evaluate().isEmpty || currentId(tester) != fast;
    expect(fastMoved, isTrue);
    await tester.pumpWidget(const SizedBox());

    await pump(tester, fall: const Duration(seconds: 10));
    final slow = currentId(tester);
    await tester.pump(const Duration(milliseconds: 1100));
    expect(currentId(tester), slow);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('干扰项落地不扣生命、不上报', (tester) async {
    await pump(tester);
    final distractorIds = cfg.distractors.map((d) => d.id).toSet();
    var checked = false;
    for (var i = 0; i < 30 && falling().evaluate().isNotEmpty; i++) {
      if (distractorIds.contains(currentId(tester))) {
        await tester.pump(const Duration(seconds: 3));
        expect(find.textContaining('生命 3'), findsOneWidget);
        expect(answers, isEmpty);
        checked = true;
        break;
      }
      await tester.tap(falling());
      await tester.pump();
    }
    expect(checked, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('回退：漏接目标扣一条生命，生命数可配置', (tester) async {
    await pump(tester, lives: 2);
    final targetIds = cfg.targets.map((t) => t.id).toSet();
    var checked = false;
    for (var i = 0; i < 30 && falling().evaluate().isNotEmpty; i++) {
      final isTarget = targetIds.contains(currentId(tester));
      await tester.pump(const Duration(seconds: 3));
      if (isTarget) {
        expect(find.textContaining('生命 1'), findsOneWidget);
        expect(find.textContaining('漏掉了'), findsOneWidget);
        checked = true;
        break;
      }
    }
    expect(checked, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('重玩后生命与已接住数回到初始值', (tester) async {
    await pump(tester, lives: 1);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(seconds: 3));
    }
    await tester.tap(find.byKey(const ValueKey('falling-restart')));
    await tester.pump();
    expect(find.textContaining('生命 1'), findsOneWidget);
    expect(find.textContaining('已接住 0/'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
