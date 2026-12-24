import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/game_hub_page.dart';
import 'package:lelexue_english/ui/ruin_page.dart';
import 'package:material_ui/material_ui.dart';

String _bank() => jsonEncode({
  'questions': [
    for (var i = 1; i <= 3; i++)
      {
        'id': 'r$i',
        'itemType': 'choose',
        'stem': {'text': '题$i'},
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
  home: RuinPage(
    assetPath: 'assets/data/pep/unit1.json',
    bankSource: src,
    today: DateTime(2026, 12, 13),
  ),
);

Future<void> _answerAll(WidgetTester tester, int option) async {
  await tester.pumpWidget(_page(_bank()));
  await tester.pumpAndSettle();
  for (var i = 0; i < 3; i++) {
    await tester.tap(find.text(option == 0 ? '对' : '错'));
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('答错提示正确答案，答对点亮石板，结算写点亮数', (tester) async {
    await tester.pumpWidget(_page(_bank()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('错'));
    await tester.pumpAndSettle();
    expect(find.textContaining('答错了，正确答案：对'), findsOneWidget);
    await tester.tap(find.text('对'));
    await tester.pumpAndSettle();
    expect(find.textContaining('点亮一块石板'), findsOneWidget);
    await tester.tap(find.text('对'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ruin-lit')), findsOneWidget);
    expect(find.text('点亮了 2 / 3 块石板'), findsOneWidget);
  });

  testWidgets('游戏大厅可进入遗迹修复，真实题库出遗迹', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: GameHubPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('遗迹修复'), 200);
    await tester.ensureVisible(find.text('遗迹修复'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('遗迹修复'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(RuinPage), findsOneWidget);
    expect(find.byKey(const Key('ruin-progress')), findsOneWidget);
  });

  testWidgets('全答对则遗迹修复成功', (tester) async {
    await _answerAll(tester, 0);
    expect(find.text('修复了 1 / 1 处遗迹'), findsOneWidget);
  });

  testWidgets('全答错则遗迹未修复', (tester) async {
    await _answerAll(tester, 1);
    expect(find.text('修复了 0 / 1 处遗迹'), findsOneWidget);
  });

  testWidgets('没有题库时显示暂无', (tester) async {
    await tester.pumpWidget(_page(jsonEncode({'questions': []})));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ruin-empty')), findsOneWidget);
  });
}
