import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/recipe_data.dart';
import 'package:lelexue_chemistry/learn/challenge_progress.dart';
import 'package:lelexue_chemistry/slices/recipe/recipe_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'recipe_test_helpers.dart';

// 闯·灭火原理台面（第七单元课题1，课本灭火实验）：三支蜡烛对比，再讲灭火三条原理。
void main() {
  late Recipe r;
  setUpAll(() {
    r = recipeIn(
      parseRecipes(File('assets/rj/g9a/data/recipes.json').readAsStringSync()),
      'u07.l1',
    )!;
  });

  Future<void> tapOp(WidgetTester tester, String card, String zone) async {
    await tester.tap(find.byKey(Key('recipe-card-$card')));
    await tester.pump();
    await tester.tap(find.byKey(Key('recipe-zone-$zone')));
    await tester.pumpAndSettle();
  }

  test('数据：三支蜡烛对比，最后讲灭火三条原理，无用量数字', () {
    expect(r.benchScene, 'candle');
    expect(r.steps.length, 6);
    expect(r.steps[0].anyOrder, isTrue);
    expect(r.steps[3].ops.length, 2);
    expect(r.steps[5].correct, contains('隔绝氧气'));
    expect(r.steps[5].correct, contains('着火点'));
    final all = r.steps.map((s) => s.prompt + s.correct + s.why).join();
    expect(RegExp(r'\d+\s*(g|克|mL|毫升)').hasMatch(all), isFalse);
  });

  testWidgets('灭火原理：每步做错有提示，做对走完通关，台面逐步变化', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final p = ChallengeProgress(
      storage: InMemoryProgressStorage(),
      userId: UserId('u-candle'),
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
      if (i == 3) {
        await expectLater(
          find.byKey(const Key('recipe-bench')),
          matchesGoldenFile('goldens/recipe_candle_extinguished.png'),
        );
      }
    }
    await finishIfPending(tester);
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(p.isCleared('u07.l1'), isTrue);
  });
}
