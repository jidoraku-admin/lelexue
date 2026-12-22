import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/dialogue_branch_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-325：对话分支冒烟——390、1280 宽能打开、不空白，
/// 用测试题库答对能玩到结算页并显示结果。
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

void main() {
  for (final width in [390.0, 1280.0]) {
    testWidgets('对话分支：${width.toInt()} 宽能打开、玩到结算页', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: DialogueBranchPage(
            assetPath: 'assets/data/pep/unit1.json',
            bankSource: _bank(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const Key('branch-progress')),
        findsOneWidget,
        reason: '整屏空白：没有进度',
      );
      expect(find.byKey(const Key('dl-option-0')), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byKey(const Key('dl-option-0')));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('branch-result')), findsOneWidget);
      expect(find.textContaining('聊得很顺利'), findsOneWidget);
    });
  }
}
