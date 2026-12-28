import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/recipe_data.dart';
import 'package:lelexue_chemistry/learn/challenge_progress.dart';
import 'package:lelexue_chemistry/slices/recipe/recipe_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'recipe_test_helpers.dart';

// 闯·石蕊纸花与二氧化碳台面（第六单元课题2，课本实验 6-5）：三朵花对比，只有第三朵变红。
void main() {
  late Recipe r;
  setUpAll(() {
    r = recipeIn(
      parseRecipes(File('assets/rj/g9a/data/recipes.json').readAsStringSync()),
      'u06.l2',
    )!;
  });

  Future<void> tapOp(WidgetTester tester, String card, String zone) async {
    await tester.tap(find.byKey(Key('recipe-card-$card')));
    await tester.pump();
    await tester.tap(find.byKey(Key('recipe-zone-$zone')));
    await tester.pumpAndSettle();
  }

  test('数据：三朵花控制变量，红了的第三朵要吹干，无用量数字', () {
    expect(r.benchScene, 'litmus');
    expect(r.steps.length, 6);
    expect(r.steps[0].correct, contains('第一朵'));
    expect(r.steps[1].correct, contains('干燥'));
    expect(r.steps[2].correct, contains('先给第三朵纸花喷水'));
    expect(r.steps[4].correct, contains('吹风机'));
    final all = r.steps.map((s) => s.prompt + s.correct + s.why).join();
    expect(RegExp(r'\d+\s*(g|克|mL|毫升)').hasMatch(all), isFalse);
  });

  testWidgets('石蕊纸花：每步做错有提示，做对走完通关，台面逐步变化', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final p = ChallengeProgress(
      storage: InMemoryProgressStorage(),
      userId: UserId('u-litmus'),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: RecipePage(recipe: r, progress: p),
      ),
    );
    await tester.tap(find.byKey(const Key('recipe-tier-basic')));
    await tester.pumpAndSettle();
    for (var i = 0; i < r.steps.length; i++) {
      final s = r.steps[i];
      final bad = s.decoys.first;
      await tapOp(tester, bad.label, s.ops.first.zone);
      expect(
        find.byKey(const Key('recipe-nudge')),
        findsOneWidget,
        reason: s.id,
      );
      expect(find.text('第 ${i + 1} / 6 步'), findsOneWidget);
      for (final o in s.ops) {
        await tapOp(tester, o.card, o.zone);
      }
      if (i == 4) {
        await expectLater(
          find.byKey(const Key('recipe-bench')),
          matchesGoldenFile('goldens/recipe_litmus_done.png'),
        );
      }
    }
    await finishIfPending(tester);
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(p.isCleared('u06.l2'), isTrue);
  });
}
