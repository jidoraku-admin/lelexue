import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/game_hub_page.dart';
import 'package:lelexue_english/ui/gate_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';

String _doors() => jsonEncode({
  'units': {
    'unit1': {
      'doors': [
        for (var i = 1; i <= 3; i++)
          {
            'id': 'd$i',
            'word': 'cat',
            'pattern': "It's a ___.",
            'keys': ['right$i', 'wrongA$i', 'wrongB$i'],
            'explain': '解释$i',
          },
      ],
    },
  },
});

void main() {
  testWidgets('游戏大厅可进入机关门，真实数据出门', (tester) async {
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
    expect(find.byKey(const Key('gate-door')), findsOneWidget);
    expect(find.byKey(const Key('gate-pattern')), findsOneWidget);
  });

  testWidgets('选对钥匙开门，错两次被拦下，通过数达标机关门开', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: GatePage(
          assetPath: 'assets/data/pep/unit1.json',
          doorsSource: _doors(),
          seed: 1,
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tapKey(String k) async {
      await tester.ensureVisible(find.byKey(Key('gate-key-$k')));
      await tester.tap(find.byKey(Key('gate-key-$k')));
      await tester.pumpAndSettle();
    }

    Future<void> next() async {
      await tester.ensureVisible(find.byKey(const Key('gate-next')));
      await tester.tap(find.byKey(const Key('gate-next')));
      await tester.pumpAndSettle();
    }

    await tapKey('right1'); // 门 1 开了
    expect(find.byKey(const Key('gate-unlocked')), findsOneWidget);
    // EN-T-626：「下一扇门」按钮上必须看得见字。
    expect(find.text('下一扇门'), findsOneWidget);
    await next();
    expect(find.text('守卫 2 / 3'), findsOneWidget);
    await tapKey('wrongA2'); // 门 2 第一次错，仍可再选
    expect(find.byKey(const Key('gate-retry')), findsOneWidget);
    // EN-T-626：提示随选错的钥匙变化（词不对让看图），不直接给答案。
    expect(find.textContaining('对不上'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('gate-retry'))).data,
      isNot(contains('right2')),
    );
    expect(find.byKey(const Key('gate-next')), findsNothing);
    await tapKey('wrongB2'); // 第二次错，被拦下
    expect(find.byKey(const Key('gate-message')), findsOneWidget);
    await next();
    expect(find.text('守卫 3 / 3'), findsOneWidget);
    await tapKey('right3');
    await next();
    expect(find.byKey(const Key('gate-result')), findsOneWidget);
    expect(find.byType(SettlementPanel), findsOneWidget); // 2/3 达标，统一结算页
  });

  testWidgets('没有机关门数据的单元显示暂无', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: GatePage(
          assetPath: 'assets/data/pep/unit1.json',
          doorsSource: '{}',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gate-empty')), findsOneWidget);
  });
}
