import 'package:shared/widgets/widgets.dart';

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'recipe_test_helpers.dart';

import 'package:lelexue_chemistry/content/lessons.dart';
import 'package:lelexue_chemistry/content/recipe_data.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:lelexue_chemistry/learn/challenge_progress.dart';
import 'package:lelexue_chemistry/slices/recipe/recipe_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'support/unlocked_storage.dart';

// C-IN-15：三盏灯、实验配方样板、三档、错题回收（设计第 4 节）。
late List<Recipe> recipes;

void main() {
  setUpAll(() {
    // 期望值从数据文件读（C-IN-22）：直接解析资源文件。
    recipes = parseRecipes(
      File('assets/rj/g9a/data/recipes.json').readAsStringSync(),
    );
  });

  test('契约：假版本数据（1 课 1 步）只靠数据就能解析并查到', () {
    const fake =
        '{"recipes":[{"lessonShortId":"u99.l1","title":"T","intro":"I",'
        '"steps":[{"id":"x-s1","prompt":"P","correct":"C","wrongs":["a","b"],'
        '"distractor":"d","hint":"h","nudge":"n","why":"w"}],"takeaway":["t"]}]}';
    final rs = parseRecipes(fake);
    expect(recipeIn(rs, 'u99.l1')!.steps.single.id, 'x-s1');
    expect(recipeIn(rs, 'u01.l1'), isNull);
    expect(
      () => parseRecipes('{"recipes":[{"lessonShortId":"a"}]}'),
      throwsFormatException,
    );
  });

  test('配方数据：每课有步骤；每步选项互异、有提示、有原因；有道理总结', () {
    expect(recipes, isNotEmpty);
    for (final r in recipes) {
      expect(
        lessonsOfUnit(int.parse(r.lessonShortId.substring(1, 3)))
            .any((l) => l.id == r.lessonShortId),
        isTrue,
      );
      expect(r.steps.length, greaterThanOrEqualTo(3));
      expect(r.takeaway, isNotEmpty);
      for (final s in r.steps) {
        final all = [s.correct, ...s.wrongs, s.distractor];
        expect(all.toSet().length, all.length, reason: s.id);
        expect(s.wrongs.length, 2);
        expect(s.hint, isNotEmpty);
        expect(s.nudge, isNotEmpty);
        expect(s.why, isNotEmpty);
      }
    }
    expect(recipeIn(recipes, 'u01.l3'), isNull);
  });

  test('真操作数据：位置存在、台面画法已知、卡不重复、干扰卡 3 张、效果键值为字符串', () {
    var handsOn = 0;
    for (final r in recipes) {
      for (final s in r.steps) {
        if (!s.handsOn) continue;
        handsOn++;
        expect(r.benchScene, isNotNull, reason: r.lessonShortId);
        expect(recipeBenchScenes, contains(r.benchScene));
        expect(s.decoys.length, 3, reason: s.id);
        final cards = [
          ...s.ops.map((o) => o.card),
          ...s.decoys.map((d) => d.label),
        ];
        expect(cards.toSet().length, cards.length, reason: s.id);
        for (final o in s.ops) {
          expect(recipeZoneLabels, contains(o.zone), reason: s.id);
          expect(o.effect, isNotEmpty, reason: s.id);
        }
      }
    }
    // 第一单元两个配方的每一步都是真操作。
    for (final id in ['u01.l1', 'u01.l2']) {
      expect(recipeIn(recipes, id)!.steps.every((s) => s.handsOn), isTrue);
    }
    expect(handsOn, greaterThanOrEqualTo(10));
  });

  test('真操作数据：坏数据抛 FormatException，老数据（无 ops）照常解析', () {
    String step(String extra) =>
        '{"id":"x-s1","prompt":"P","correct":"C","wrongs":["a","b"],'
        '"distractor":"d","hint":"h","nudge":"n","why":"w"$extra}';
    String recipe(String steps, [String extra = '']) =>
        '{"recipes":[{"lessonShortId":"u99.l1","title":"T","intro":"I",'
        '"steps":[$steps],"takeaway":["t"]$extra}]}';
    const op = '{"card":"X","zone":"tube","effect":{"k":"v"}}';
    const decoys =
        '[{"label":"d1"},{"label":"d2","nudge":"n2"},{"label":"d3"}]';
    final ok = recipe(
      step(',"ops":[$op],"decoys":$decoys'),
      ',"benchScene":"heat","benchInit":{"k":"0"}',
    );
    final r = parseRecipes(ok).single;
    expect(r.steps.single.ops.single.zone, 'tube');
    expect(r.steps.single.decoys[1].nudge, 'n2');
    expect(r.benchInit, {'k': '0'});
    expect(parseRecipes(recipe(step(''))).single.steps.single.handsOn, isFalse);
    for (final bad in [
      // 位置不存在
      recipe(
        step(
          ',"ops":[{"card":"X","zone":"nowhere","effect":{}}],"decoys":$decoys',
        ),
        ',"benchScene":"heat"',
      ),
      // 缺 benchScene
      recipe(step(',"ops":[$op],"decoys":$decoys')),
      // 干扰卡不是 3 张
      recipe(
        step(',"ops":[$op],"decoys":[{"label":"d1"}]'),
        ',"benchScene":"heat"',
      ),
      // 卡与操作卡重名
      recipe(
        step(
          ',"ops":[$op],"decoys":[{"label":"X"},{"label":"b"},{"label":"c"}]',
        ),
        ',"benchScene":"heat"',
      ),
      // 效果值不是字符串
      recipe(
        step(
          ',"ops":[{"card":"X","zone":"tube","effect":{"k":1}}],"decoys":$decoys',
        ),
        ',"benchScene":"heat"',
      ),
      // 台面画法不认识
      recipe(step(''), ',"benchScene":"zzz"'),
    ]) {
      expect(() => parseRecipes(bad), throwsFormatException);
    }
  });

  test('进度：通关、档位、错步落盘，换实例可恢复', () async {
    final storage = InMemoryProgressStorage();
    final u = UserId('u-chal-1');
    final a = ChallengeProgress(storage: storage, userId: u);
    await a.addWrong('u01.l2', 'r2-s1');
    await a.addWrong('u01.l2', 'r2-s2');
    await a.markCleared('u01.l2', 'basic');
    final b = ChallengeProgress(storage: storage, userId: u);
    await b.load();
    expect(b.isCleared('u01.l2'), isTrue);
    expect(b.isCleared('u01.l1'), isFalse);
    expect(b.tierOf('u01.l2'), 'basic');
    expect(b.wrongSteps('u01.l2'), {'r2-s1', 'r2-s2'});
    await b.clearWrong('u01.l2', ['r2-s1', 'r2-s2']);
    expect(b.wrongCount, 0);
  });

  /// 点选卡片再点台面位置。
  Future<void> tapOp(WidgetTester tester, String card, String zone) async {
    await tester.tap(find.byKey(Key('recipe-card-$card')));
    await tester.pump();
    await tester.tap(find.byKey(Key('recipe-zone-$zone')));
    await tester.pumpAndSettle();
  }

  Future<void> doOps(WidgetTester tester, RecipeStep s) async {
    for (final o in s.ops) {
      await tapOp(tester, o.card, o.zone);
    }
  }

  /// 拖动卡片到台面位置。
  Future<void> dragOp(WidgetTester tester, String card, String zone) async {
    final from = tester.getCenter(find.byKey(Key('recipe-card-$card')));
    final to = tester.getCenter(find.byKey(Key('recipe-zone-$zone')));
    final g = await tester.startGesture(from);
    await g.moveTo(from + const Offset(0, -30));
    await g.moveTo(to);
    await g.up();
    await tester.pumpAndSettle();
  }

  Future<void> pickCorrect(WidgetTester tester, RecipeStep s) async {
    if (s.handsOn) {
      await doOps(tester, s);
      return;
    }
    await tester.tap(find.text(s.correct));
    await tester.pumpAndSettle();
  }

  void bigScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  int cardCount(WidgetTester tester) =>
      tester.widgetList(find.byType(Draggable<String>)).length;

  testWidgets('配方页：基础档有提示；放错只给方向提示不扣分可重试；全做对通关给道理并落盘', (tester) async {
    bigScreen(tester);
    final p = ChallengeProgress(
      storage: InMemoryProgressStorage(),
      userId: UserId('u-chal-2'),
    );
    final r = recipeIn(recipes, 'u01.l2')!;
    await tester.pumpWidget(
      MaterialApp(
        home: RecipePage(recipe: r, progress: p),
      ),
    );
    await tester.tap(find.byKey(const Key('recipe-tier-basic')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('recipe-hint')), findsOneWidget);
    expect(find.byKey(const Key('recipe-bench')), findsOneWidget);
    // 基础档：一张操作卡 + 两张干扰卡，没有三选一按钮。
    expect(cardCount(tester), 3);
    expect(find.byType(ChoiceTile), findsNothing);
    // 故意放错：干扰卡放到试管上 → 温和提示，不扣分，记入待回收，仍在第 1 步。
    await tapOp(tester, r.steps[0].decoys[0].label, 'tube');
    expect(find.byKey(const Key('recipe-nudge')), findsOneWidget);
    expect(find.text('第 1 / ${r.steps.length} 步'), findsOneWidget);
    expect(p.wrongSteps('u01.l2'), {'r2-s1'});
    // 重试：做对。
    await doOps(tester, r.steps[0]);
    expect(find.byKey(const Key('recipe-nudge')), findsNothing);
    expect(find.text('第 2 / ${r.steps.length} 步'), findsOneWidget);
    expect(find.byKey(const Key('recipe-last-why')), findsOneWidget);
    // 第 2 步（加液体）用拖动完成。
    await dragOp(tester, r.steps[1].ops[0].card, r.steps[1].ops[0].zone);
    expect(find.text('第 3 / ${r.steps.length} 步'), findsOneWidget);
    // 台面状态跟着变：用 golden 留一张「夹好试管、口斜向上」前的台面。
    await doOps(tester, r.steps[2]);
    await doOps(tester, r.steps[3]);
    await doOps(tester, r.steps[4]);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/recipe_heat_lit.png'),
    );
    for (final s in r.steps.skip(5)) {
      await pickCorrect(tester, s);
    }
    await finishIfPending(tester);
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.byType(SettlementPanel), findsOneWidget);
    expect(find.text('完成，回到课'), findsWidgets);
    // 决定 0094：配方挑战结算页 golden 图。
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/recipe_settlement.png'),
    );
    await tester.ensureVisible(find.text('你刚才用到的道理'));
    await tester.tap(find.text('你刚才用到的道理'));
    await tester.pump();
    expect(find.textContaining(r.takeaway.first), findsOneWidget);
    expect(p.isCleared('u01.l2'), isTrue);
    expect(p.tierOf('u01.l2'), 'basic');
  });

  testWidgets('顺序和位置：卡放错位置、提前用后面的卡，都只提示不前进', (tester) async {
    bigScreen(tester);
    final p = ChallengeProgress(
      storage: InMemoryProgressStorage(),
      userId: UserId('u-chal-2b'),
    );
    final r = recipeIn(recipes, 'u01.l2')!;
    // 只重做点灯这一步（r2-s7：先取灯帽、再点火）。
    await tester.pumpWidget(
      MaterialApp(
        home: RecipePage(recipe: r, progress: p, onlySteps: const {'r2-s7'}),
      ),
    );
    await tester.tap(find.byKey(const Key('recipe-tier-standard')));
    await tester.pumpAndSettle();
    final s = r.steps.firstWhere((e) => e.id == 'r2-s7');
    // 先点火（顺序不对）。
    await tapOp(tester, s.ops[1].card, 'lamp');
    expect(find.byKey(const Key('recipe-nudge')), findsOneWidget);
    expect(find.text('第 1 / 1 步'), findsOneWidget);
    // 做对第一个动作：卡片变成「已用」。
    await tapOp(tester, s.ops[0].card, 'lamp');
    expect(find.text('✓ ${s.ops[0].card}'), findsOneWidget);
    expect(find.byKey(const Key('recipe-nudge')), findsNothing);
    await tapOp(tester, s.ops[1].card, 'lamp');
    await finishIfPending(tester);
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });

  testWidgets('标准档：提示按需看；提高档：多一张干扰卡且连错 2 次降为标准', (tester) async {
    bigScreen(tester);
    final p = ChallengeProgress(
      storage: InMemoryProgressStorage(),
      userId: UserId('u-chal-3'),
    );
    final r = recipeIn(recipes, 'u01.l1')!;
    await tester.pumpWidget(
      MaterialApp(
        home: RecipePage(recipe: r, progress: p),
      ),
    );
    await tester.tap(find.byKey(const Key('recipe-tier-standard')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('recipe-hint')), findsNothing);
    await tester.tap(find.byKey(const Key('recipe-hint-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('recipe-hint')), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        home: RecipePage(recipe: r, progress: p),
      ),
    );
    await tester.tap(find.byKey(const Key('recipe-tier-advanced')));
    await tester.pumpAndSettle();
    final s = r.steps[0];
    expect(cardCount(tester), s.ops.length + 3);
    expect(find.byKey(const Key('recipe-hint')), findsNothing);
    expect(find.byKey(const Key('recipe-hint-button')), findsNothing);
    await tapOp(tester, s.decoys[0].label, 'beaker');
    expect(find.byKey(const Key('recipe-downgraded')), findsNothing);
    await tapOp(tester, s.decoys[1].label, 'beaker');
    expect(find.byKey(const Key('recipe-downgraded')), findsOneWidget);
    expect(find.byKey(const Key('recipe-hint')), findsOneWidget);
    // 标准档摆 2 张干扰卡，前面两次已经用掉（划掉后不能再拖）。
    expect(cardCount(tester), s.ops.length);
    // 辨别变化台面：冰块放进烧杯后冰变成水（状态更新，画面留 golden）。
    await tapOp(tester, s.ops[0].card, s.ops[0].zone);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/recipe_change_ice.png'),
    );
  });

  testWidgets('没有 ops 的步骤保持三选一（其他单元的老数据）', (tester) async {
    bigScreen(tester);
    final p = ChallengeProgress(
      storage: InMemoryProgressStorage(),
      userId: UserId('u-chal-legacy'),
    );
    final r = parseRecipes(
      '{"recipes":[{"lessonShortId":"u02.l1","title":"T","intro":"I",'
      '"steps":[{"id":"x-s1","prompt":"P","correct":"C","wrongs":["a","b"],'
      '"distractor":"d","hint":"h","nudge":"n","why":"w"}],"takeaway":["t"]}]}',
    ).single;
    await tester.pumpWidget(
      MaterialApp(
        home: RecipePage(recipe: r, progress: p),
      ),
    );
    await tester.tap(find.byKey(const Key('recipe-tier-basic')));
    await tester.pumpAndSettle();
    expect(find.byType(ChoiceTile), findsNWidgets(3));
    expect(find.byKey(const Key('recipe-bench')), findsNothing);
    await tester.tap(find.text('a'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('recipe-nudge')), findsOneWidget);
    await tester.tap(find.text('C'));
    await tester.pumpAndSettle();
    await finishIfPending(tester);
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });

  testWidgets('中途退出：不通关，已放错的步骤留在待回收', (tester) async {
    bigScreen(tester);
    final p = ChallengeProgress(
      storage: InMemoryProgressStorage(),
      userId: UserId('u-chal-quit'),
    );
    final r = recipeIn(recipes, 'u01.l2')!;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(c).push(
                  MaterialPageRoute<void>(
                    builder: (_) => RecipePage(recipe: r, progress: p),
                  ),
                ),
                child: const Text('开始闯'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('开始闯'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('recipe-tier-basic')));
    await tester.pumpAndSettle();
    await tapOp(tester, r.steps[0].decoys[0].label, 'tube');
    await doOps(tester, r.steps[0]);
    // 退出：点页头关闭（返回）。
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.pop();
    await tester.pumpAndSettle();
    expect(find.text('开始闯'), findsOneWidget);
    expect(p.isCleared('u01.l2'), isFalse);
    expect(p.wrongSteps('u01.l2'), {'r2-s1'});
  });

  testWidgets('错题回收小关：只重做错步，做对后清空待回收，不改通关状态', (tester) async {
    bigScreen(tester);
    final p = ChallengeProgress(
      storage: InMemoryProgressStorage(),
      userId: UserId('u-chal-4'),
    );
    await p.addWrong('u01.l2', 'r2-s2');
    final r = recipeIn(recipes, 'u01.l2')!;
    await tester.pumpWidget(
      MaterialApp(
        home: RecipePage(
          recipe: r,
          progress: p,
          onlySteps: p.wrongSteps('u01.l2'),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('recipe-tier-basic')));
    await tester.pumpAndSettle();
    expect(find.text('第 1 / 1 步'), findsOneWidget);
    await pickCorrect(tester, r.steps.firstWhere((e) => e.id == 'r2-s2'));
    await finishIfPending(tester);
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(p.wrongCount, 0);
    expect(p.isCleared('u01.l2'), isFalse);
  });

  testWidgets('入口：三盏灯；未集齐知识卡时挑战上锁，集齐后开放并可通关点亮闯灯', (tester) async {
    tester.view.physicalSize = const Size(800, 9000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final userId = UserId('u-chal-5');
    final storage = await unlockedStorage(userId);
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: userId,
          subject: SubjectCode.chemistry,
          onExit: () {},
          storage: storage,
        ),
      ),
    );
    final challenge = find.byKey(const Key('chem-lesson-u01.l2-challenge'));
    await findInEntry(tester, challenge);
    expect(
      find.byKey(const Key('chem-lesson-u01.l2-light-learn')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('chem-lesson-u01.l2-light-practice')),
      findsOneWidget,
    );
    expect(lightOff('u01.l2', 'challenge'), findsWidgets);
    await tester.tap(challenge);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('recipe-tier-basic')));
    await tester.pumpAndSettle();
    for (final s in recipeIn(recipes, 'u01.l2')!.steps) {
      await pickCorrect(tester, s);
    }
    await finishIfPending(tester);
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    await tester.tap(find.textContaining('回到课'));
    await tester.pumpAndSettle();
    await findInEntry(
      tester,
      find.byKey(const Key('chem-lesson-u01.l2-light-challenge')),
    );
    expect(lightOn('u01.l2', 'challenge'), findsOneWidget);
  });
}
