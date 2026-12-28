import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'recipe_test_helpers.dart';

import 'package:lelexue_chemistry/content/recipe_data.dart';
import 'package:lelexue_chemistry/learn/challenge_progress.dart';
import 'package:lelexue_chemistry/slices/recipe/recipe_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

// 闯·气体制取台面（氧气制取，实验活动1）：台面按课本装置画，做错有后果提示。
void main() {
  late Recipe r;
  setUpAll(() {
    r = recipeIn(
      parseRecipes(File('assets/rj/g9a/data/recipes.json').readAsStringSync()),
      'u02.a1',
    )!;
  });

  Future<void> tapOp(WidgetTester tester, String card, String zone) async {
    await tester.tap(find.byKey(Key('recipe-card-$card')));
    await tester.pump();
    await tester.tap(find.byKey(Key('recipe-zone-$zone')));
    await tester.pumpAndSettle();
  }

  testWidgets('氧气制取：每步做错有后果提示，做对走完六步通关，台面逐步变化', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final p = ChallengeProgress(
      storage: InMemoryProgressStorage(),
      userId: UserId('u-gas'),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: RecipePage(recipe: r, progress: p),
      ),
    );
    await tester.tap(find.byKey(const Key('recipe-tier-basic')));
    await tester.pumpAndSettle();
    expect(r.steps.length, 7);
    for (var i = 0; i < r.steps.length; i++) {
      final s = r.steps[i];
      // 每步先放一张会出事的干扰卡：有具体后果的提示，仍留在本步。
      final bad = s.decoys.first;
      await tapOp(tester, bad.label, s.ops.first.zone);
      expect(
        find.byKey(const Key('recipe-nudge')),
        findsOneWidget,
        reason: s.id,
      );
      expect(find.text('第 ${i + 1} / 7 步'), findsOneWidget);
      for (final o in s.ops) {
        await tapOp(tester, o.card, o.zone);
      }
      if (i == 3) {
        await expectLater(
          find.byKey(const Key('recipe-bench')),
          matchesGoldenFile('goldens/recipe_gas_collecting.png'),
        );
      }
      if (i == 6) {
        await expectLater(
          find.byKey(const Key('recipe-bench')),
          matchesGoldenFile('goldens/recipe_gas_relight.png'),
        );
      }
    }
    await finishIfPending(tester);
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(p.isCleared('u02.a1'), isTrue);
  });
}
