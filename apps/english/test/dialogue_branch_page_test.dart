import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/dialogue_branch_page.dart';
import 'package:lelexue_english/ui/game_hub_page.dart';
import 'package:material_ui/material_ui.dart';

String _bank() => jsonEncode({
  'questions': [
    for (var i = 1; i <= 3; i++)
      {
        'id': 'd$i',
        'itemType': 'complete_dialogue',
        'level': 2,
        'stem': {'text': 'A$i: Hi!\n____\nA$i: Nice.'},
        'options': [
          {'text': '对'},
          {'text': '错'},
        ],
        'answer': {'kind': 'choice', 'index': 0},
        'explanation': {'text': '解释$i'},
      },
  ],
});

Widget _page(String src) => MaterialApp(
  home: DialogueBranchPage(
    assetPath: 'assets/data/pep/unit1.json',
    bankSource: src,
  ),
);

void main() {
  // EN-T-513：对话分支（重复标签、空的「对方：」）真玩评分不合格，游戏大厅已下线；页面仍可直接打开。
  testWidgets('游戏大厅不再列出对话分支；真实题库直接打开仍出对话', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: GameHubPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    expect(find.text('对话分支'), findsNothing);
    await tester.pumpWidget(
      const MaterialApp(
        home: DialogueBranchPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DialogueBranchPage), findsOneWidget);
    expect(find.byKey(const Key('branch-progress')), findsOneWidget);
  });

  testWidgets('选对顺利，错两次走岔路，顺利数达标聊天成功', (tester) async {
    await tester.pumpWidget(_page(_bank()));
    await tester.pumpAndSettle();
    // 选项按题 id 固定洗牌，按文字点：0=对（正确），1=错。
    Future<void> pick(int i) async {
      await tester.tap(find.text(i == 0 ? '对' : '错'));
      await tester.pumpAndSettle();
    }

    await pick(0);
    expect(find.text('第 2 / 3 句'), findsOneWidget);
    await pick(1);
    expect(find.byKey(const Key('branch-retry')), findsOneWidget);
    expect(find.byKey(const Key('branch-smooth-d1')), findsOneWidget);
    await pick(1);
    expect(find.byKey(const Key('branch-detour-d2')), findsOneWidget);
    expect(find.text('第 3 / 3 句'), findsOneWidget);
    await pick(0);
    expect(find.byKey(const Key('branch-result')), findsOneWidget);
    expect(find.textContaining('一组'), findsOneWidget);
  });

  testWidgets('没有题库时显示暂无', (tester) async {
    await tester.pumpWidget(_page(jsonEncode({'questions': []})));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('branch-empty')), findsOneWidget);
  });
}
