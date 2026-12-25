import 'package:shared/widgets/widgets.dart';

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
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

  Future<void> pickCorrect(WidgetTester tester, RecipeStep s) async {
    await tester.tap(find.text(s.correct));
    await tester.pumpAndSettle();
  }

  testWidgets('配方页：基础档有提示；选错给温和提示不扣分；通关给道理并落盘', (tester) async {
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
    // 基础档两个错项 + 一个正确项。
    expect(find.byType(ChoiceTile), findsNWidgets(3));
    await tester.tap(find.text(r.steps[0].wrongs[0]));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('recipe-nudge')), findsOneWidget);
    expect(find.text('第 1 / 5 步'), findsOneWidget);
    expect(p.wrongSteps('u01.l2'), {'r2-s1'});
    for (final s in r.steps) {
      await pickCorrect(tester, s);
    }
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.byType(SettlementPanel), findsOneWidget);
    expect(find.text('下一步'), findsWidgets);
    // 决定 0094：配方挑战结算页 golden 图。
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/recipe_settlement.png'),
    );
    await tester.tap(find.text('这一局学到了什么'));
    await tester.pump();
    await tester.tap(find.text('你刚才用到的道理'));
    await tester.pump();
    expect(find.textContaining(r.takeaway.first), findsOneWidget);
    expect(p.isCleared('u01.l2'), isTrue);
    expect(p.tierOf('u01.l2'), 'basic');
  });

  testWidgets('标准档：提示按需看；提高档：多一个干扰项且连错 2 次降为标准', (tester) async {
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
    expect(find.byType(ChoiceTile), findsNWidgets(4));
    expect(find.byKey(const Key('recipe-hint')), findsNothing);
    expect(find.byKey(const Key('recipe-hint-button')), findsNothing);
    await tester.tap(find.text(r.steps[0].wrongs[0]));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('recipe-downgraded')), findsNothing);
    await tester.tap(find.text(r.steps[0].wrongs[1]));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('recipe-downgraded')), findsOneWidget);
    expect(find.byKey(const Key('recipe-hint')), findsOneWidget);
    expect(find.byType(ChoiceTile), findsNWidgets(3));
  });

  testWidgets('错题回收小关：只重做错步，做对后清空待回收，不改通关状态', (tester) async {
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
    await pickCorrect(tester, r.steps[1]);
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
    expect(find.text('闯 未亮'), findsWidgets);
    await tester.tap(challenge);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('recipe-tier-basic')));
    await tester.pumpAndSettle();
    for (final s in recipeIn(recipes, 'u01.l2')!.steps) {
      await pickCorrect(tester, s);
    }
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    await tester.tap(find.text('回到课'));
    await tester.pumpAndSettle();
    await findInEntry(
      tester,
      find.byKey(const Key('chem-lesson-u01.l2-light-challenge')),
    );
    expect(find.text('闯 已亮'), findsOneWidget);
  });
}
