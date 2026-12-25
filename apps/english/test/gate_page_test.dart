import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/game_hub_page.dart';
import 'package:lelexue_english/ui/gate_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';

String _bank() => jsonEncode({
  'questions': [
    for (var i = 1; i <= 3; i++)
      {
        'id': 'g$i',
        'itemType': 'transform',
        'level': 2,
        'stem': {'text': '题$i'},
        'answer': {
          'kind': 'text',
          'accepted': ['ok$i'],
        },
        'explanation': {'text': '解释$i'},
      },
  ],
});

void main() {
  testWidgets('游戏大厅可进入机关门，真实题库出守卫', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: GameHubPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('机关门'), 200);
    await tester.tap(find.text('机关门'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GatePage), findsOneWidget);
    expect(find.byKey(const Key('gate-progress')), findsOneWidget);
  });

  testWidgets('答对放行，答错两次被拦下，通过数达标门开', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: GatePage(
          assetPath: 'assets/data/pep/unit1.json',
          bankSource: _bank(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> answer(String s) async {
      await tester.enterText(find.byKey(const Key('tf-input')), s);
      await tester.pump();
      await tester.tap(find.byKey(const Key('tf-submit')));
      await tester.pumpAndSettle();
    }

    await answer('ok1'); // 守卫 1 通过
    expect(find.text('守卫 2 / 3'), findsOneWidget);
    await answer('bad'); // 守卫 2 第一次错，仍在守卫 2
    expect(find.text('守卫 2 / 3'), findsOneWidget);
    expect(find.byKey(const Key('gate-retry')), findsOneWidget);
    await answer('bad'); // 第二次错，被拦下
    expect(find.text('守卫 3 / 3'), findsOneWidget);
    await answer('ok3');
    expect(find.byKey(const Key('gate-result')), findsOneWidget);
    expect(find.byType(SettlementPanel), findsOneWidget); // 2/3 达标，统一结算页
  });

  testWidgets('没有句型题库的单元显示暂无', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: GatePage(
          assetPath: 'assets/data/pep/unit1.json',
          bankSource: '{}',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gate-empty')), findsOneWidget);
  });
}
