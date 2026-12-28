import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/recipe_data.dart';
import 'package:lelexue_chemistry/learn/challenge_progress.dart';
import 'package:lelexue_chemistry/slices/recipe/recipe_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

// 闯台面做错后的反馈：出事标记、该放的位置亮出来、用过的干扰卡划掉、可乱序的步骤。
void main() {
  late Recipe r;
  setUpAll(() {
    r = recipeIn(
      parseRecipes(File('assets/rj/g9a/data/recipes.json').readAsStringSync()),
      'u02.a1',
    )!;
  });

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final p = ChallengeProgress(
      storage: InMemoryProgressStorage(),
      userId: UserId('u-mishap'),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: RecipePage(recipe: r, progress: p),
      ),
    );
    await tester.tap(find.byKey(const Key('recipe-tier-basic')));
    await tester.pumpAndSettle();
  }

  Future<void> drop(WidgetTester tester, String card, String zone) async {
    await tester.tap(find.byKey(Key('recipe-card-$card')));
    await tester.pump();
    await tester.tap(find.byKey(Key('recipe-zone-$zone')));
    await tester.pumpAndSettle();
  }

  testWidgets('放错干扰卡：提示写「出事了」，卡片划掉不能再用', (tester) async {
    await start(tester);
    final s = r.steps.first;
    final bad = s.decoys.first;
    await drop(tester, bad.label, s.ops.first.zone);
    final nudge = tester.widget<Text>(find.byKey(const Key('recipe-nudge')));
    expect(nudge.data, startsWith('出事了：'));
    expect(find.text('✗ ${bad.label}'), findsOneWidget);
  });

  testWidgets('卡对了位置错了：提示写出该放的位置', (tester) async {
    await start(tester);
    final s = r.steps.first;
    // 第一个操作是「导管一端放入水中」，放到试管上是错位置。
    await drop(tester, s.ops.first.card, 'gtube');
    final nudge = tester.widget<Text>(find.byKey(const Key('recipe-nudge')));
    expect(nudge.data, contains('水槽'));
    expect(nudge.data, isNot(startsWith('出事了')));
  });

  test('anyOrder 步骤解析为可乱序，其余步骤按顺序', () {
    expect(r.steps.every((s) => !s.anyOrder), isTrue);
    final json = File('assets/rj/g9a/data/recipes.json')
        .readAsStringSync()
        .replaceFirst('"id": "a1-s1",', '"id": "a1-s1",\n "anyOrder": true,');
    final r2 = recipeIn(parseRecipes(json), 'u02.a1')!;
    expect(r2.steps.first.anyOrder, isTrue);
    expect(r2.steps[1].anyOrder, isFalse);
  });
}
