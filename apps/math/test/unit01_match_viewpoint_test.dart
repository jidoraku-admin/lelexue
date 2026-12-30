import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';

// MA-03-c：视角配对（match_viewpoint）与 k001、k004 数据联调（#3，数学-09）。
// 读取应用实际打包的题库资源，经 items_loader → Unit01Page → judge 走完整作答流程。
// S-09-d 审计结论：第一单元无框架迁移项，故本测试不依赖 packages/shared 的玩法框架。
const _assetPath = 'assets/pep/g3a/data/math-g3-unit01-items.json';
const _correct = '对啦！你已经会从不同的地方看啦。';

void main() {
  final all = parseUnit01Items(File(_assetPath).readAsStringSync());
  final viewpoint = _firstPerKp(all)
      .where((i) => i.game == 'match_viewpoint')
      .toList();

  // 每次用新的 key 重建页面，避免沿用上一次作答的状态。
  Future<void> pump(WidgetTester tester, List<Unit01Item> items) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Unit01Page(
              key: UniqueKey(),
              items: items,
              showConcepts: false,
            ),
          ),
        ),
      );

  test('match_viewpoint 恰为 k001、k004 两题', () {
    expect(viewpoint.map((i) => i.id).toList(), [
      'math.g3.v1.u01.k001',
      'math.g3.v1.u01.k004',
    ]);
  });

  for (final item in viewpoint) {
    testWidgets('${item.id}：显示题干与全部选项，选中答案判对', (tester) async {
      await pump(tester, [item]);
      expect(find.text(item.prompt), findsOneWidget);
      for (final o in item.options) {
        expect(find.byKey(Key('option-$o')), findsOneWidget);
      }
      await tester.tap(find.byKey(Key('option-${item.answer}')));
      await tester.pump();
      expect(find.text(_correct), findsOneWidget);
    });

    testWidgets('${item.id}：每个干扰项判错并显示本题提示，随后可重试答对', (tester) async {
      for (final d in item.distractors) {
        await pump(tester, [item]);
        await tester.tap(find.byKey(Key('option-$d')));
        await tester.pump();
        expect(find.textContaining(item.hint!), findsOneWidget, reason: d);
        await tester.tap(find.byKey(Key('option-${item.answer}')));
        await tester.pump();
        expect(find.textContaining(item.hint!), findsNothing, reason: d);
        expect(find.text(_correct), findsOneWidget);
      }
    });
  }

  testWidgets('两题连续作答：结算页只按每题首次作答计分', (tester) async {
    await pump(tester, viewpoint);
    await tester.tap(
      find.byKey(Key('option-${viewpoint[0].distractors.first}')),
    );
    await tester.pump();
    await tester.tap(find.byKey(Key('option-${viewpoint[0].answer}')));
    await tester.pump();
    await tester.tap(find.text('下一题'));
    await tester.pump();
    expect(find.text(viewpoint[1].prompt), findsOneWidget);
    await tester.tap(find.byKey(Key('option-${viewpoint[1].answer}')));
    await tester.pump();
    await tester.tap(find.text('下一题'));
    await tester.pump();
    // k001 首次答错，k004 首次答对。
    expect(find.text('本轮答对 1 / 2 题'), findsOneWidget);
  });
}

/// 每个知识点取第一题（MA-07-e 起每点 5 题；本测试只验玩法与结算）。
List<Unit01Item> _firstPerKp(List<Unit01Item> all) {
  final seen = <String>{};
  return [
    for (final i in all)
      if (seen.add(i.id)) i,
  ];
}
