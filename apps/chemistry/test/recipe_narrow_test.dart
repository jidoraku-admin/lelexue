import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'recipe_test_helpers.dart';

import 'package:lelexue_chemistry/content/recipe_data.dart';
import 'package:lelexue_chemistry/learn/challenge_progress.dart';
import 'package:lelexue_chemistry/slices/recipe/recipe_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

// 手机常见屏幕（390×844、360×640）上，四个真实验的每一步：台面、所有卡片、提示都
// 不用滚动就在屏幕里，学生不会以为卡住了。
void main() {
  final recipes = parseRecipes(
    File('assets/rj/g9a/data/recipes.json').readAsStringSync(),
  );
  const sizes = [Size(390, 844), Size(360, 640)];
  const ids = ['u02.a1', 'u04.a2', 'u06.a3', 'u07.a4'];

  Future<void> tapOp(WidgetTester tester, String card, String zone) async {
    await tester.tap(find.byKey(Key('recipe-card-$card')));
    await tester.pumpAndSettle(); // 选中卡片后页面可能自动滚动，等它停稳
    await tester.tap(find.byKey(Key('recipe-zone-$zone')));
    await tester.pumpAndSettle();
  }

  for (final size in sizes) {
    for (final id in ids) {
      for (final tier in ['basic', 'standard', 'advanced']) {
        testWidgets(
          '${size.width.toInt()}×${size.height.toInt()} $id $tier：不用滚动就能操作',
          (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);
            final r = recipeIn(recipes, id)!;
            final p = ChallengeProgress(
              storage: InMemoryProgressStorage(),
              userId: UserId('u-narrow'),
            );
            await tester.pumpWidget(
              MaterialApp(
                home: RecipePage(recipe: r, progress: p),
              ),
            );
            // 选档页第一屏是现象画面（共用模板），矮屏上后面的档要滚一下才露出来；
            // 「不用滚动」说的是进了某一档之后的每一步，所以这里先滚到该档再点。
            await tester.scrollUntilVisible(
              find.byKey(Key('recipe-tier-$tier')),
              120,
              scrollable: find.byType(Scrollable).first,
            );
            await tester.pumpAndSettle();
            await tester.tap(find.byKey(Key('recipe-tier-$tier')));
            await tester.pumpAndSettle();
            final screen = Offset.zero & size;
            void inside(String what, Finder f, String reason) {
              expect(f, findsWidgets, reason: '$reason 找不到 $what');
              for (final e in f.evaluate()) {
                final box = tester.getRect(find.byWidget(e.widget).first);
                expect(
                  screen.contains(box.bottomCenter - const Offset(0, 1)) &&
                      box.top >= 0,
                  isTrue,
                  reason: '$reason：$what 超出屏幕 $box',
                );
              }
            }

            for (var i = 0; i < r.steps.length; i++) {
              final s = r.steps[i];
              inside('台面', find.byKey(const Key('recipe-bench')), s.id);
              for (final o in s.ops) {
                inside('卡片', find.byKey(Key('recipe-card-${o.card}')), s.id);
                inside('位置', find.byKey(Key('recipe-zone-${o.zone}')), s.id);
              }
              // 做错一次，提示和卡片仍都在屏幕里
              await tapOp(tester, s.decoys.first.label, s.ops.first.zone);
              inside('提示', find.byKey(const Key('recipe-nudge')), s.id);
              for (final o in s.ops) {
                inside(
                  '卡片',
                  find.byKey(Key('recipe-card-${o.card}')),
                  '${s.id}（错后）',
                );
              }
              for (final o in s.ops) {
                await tapOp(tester, o.card, o.zone);
              }
            }
            await finishIfPending(tester);
          },
        );
      }
    }
  }
}
