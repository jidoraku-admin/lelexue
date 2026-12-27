import 'package:shared/widgets/widgets.dart' show Mascot;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/game_hub_page.dart';
import 'package:lelexue_english/ui/treasure_page.dart';
import 'package:material_ui/material_ui.dart';

String _bank() => jsonEncode({
  'questions': [
    for (var i = 1; i <= 3; i++)
      {
        'id': 't$i',
        'itemType': 'listen_choose',
        'stem': {'text': '听音选图$i', 'audio': 'apple'},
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
  home: TreasurePage(assetPath: 'assets/data/pep/unit1.json', bankSource: src),
);

void main() {
  setUp(() => SpeechPlayer.enabled = false);

  testWidgets('游戏大厅可进入寻宝配对，真实题库出宝藏', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: GameHubPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('寻宝配对'), 200);
    await tester.ensureVisible(find.text('寻宝配对'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('寻宝配对'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TreasurePage), findsOneWidget);
    expect(find.byKey(const Key('treasure-progress')), findsOneWidget);
  });

  testWidgets('选对找到宝藏，错两次错过，找到数达标则成功', (tester) async {
    await tester.pumpWidget(_page(_bank()));
    await tester.pumpAndSettle();
    Future<void> pick(int i) async {
      await tester.tap(find.text(i == 0 ? '对' : '错'));
      await tester.pumpAndSettle();
    }

    await pick(0);
    expect(find.text('点一格挖宝：第 2 格（共 3 格）'), findsOneWidget);
    await pick(1);
    expect(find.byKey(const Key('treasure-retry')), findsOneWidget);
    // EN-T-580：答错提示不念出讲解（讲解里写着答案）。
    expect(
      tester.widget<Text>(find.byKey(const Key('treasure-retry'))).data,
      '没找到，再听一遍，再试一次。',
    );
    await pick(1);
    expect(find.text('点一格挖宝：第 3 格（共 3 格）'), findsOneWidget);
    // EN-T-596：错满次数换到下一格后，不再留着上一格的「没找到，再试一次」。
    expect(find.byKey(const Key('treasure-retry')), findsNothing);
    expect(find.byKey(const Key('treasure-skipped')), findsOneWidget);
    await pick(0);
    expect(find.byKey(const Key('treasure-result')), findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget, reason: '没有乐乐');
    expect(find.byIcon(Icons.star_rounded), findsWidgets);
    expect(find.text('回到课'), findsOneWidget);
    expect(find.text('这一局学到了什么'), findsOneWidget);
    expect(find.text('再来一组'), findsOneWidget);
  });

  testWidgets('EN-T-608：题库够多时一局 9 格，宝藏不再只有固定 3 格', (tester) async {
    final src = jsonEncode({
      'questions': [
        for (var i = 1; i <= 12; i++)
          {
            'id': 't$i',
            'itemType': 'listen_choose',
            'stem': {'text': '听音选图$i', 'audio': 'apple'},
            'options': [
              {'text': '对'},
              {'text': '错'},
            ],
            'answer': {'kind': 'choice', 'index': 0},
            'explanation': {'text': '解释$i'},
          },
      ],
    });
    await tester.pumpWidget(
      MaterialApp(
        home: TreasurePage(
          assetPath: 'assets/data/pep/unit1.json',
          bankSource: src,
          seed: 7,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('点一格挖宝：第 1 格（共 9 格）'), findsOneWidget);
  });

  testWidgets('没有题库时显示暂无', (tester) async {
    await tester.pumpWidget(_page(jsonEncode({'questions': []})));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('treasure-empty')), findsOneWidget);
  });

  testWidgets('寻宝配对：听满两遍后才可看字（EN-T-467）', (tester) async {
    await tester.pumpWidget(_page(_bank()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('treasure-caption')), findsOneWidget);
    expect(find.text('看字'), findsNothing);
    await tester.tap(find.byKey(const Key('lc-play')));
    await tester.pump();
    expect(find.text('看字'), findsNothing);
    await tester.tap(find.byKey(const Key('lc-play')));
    await tester.pump();
    expect(find.text('看字'), findsOneWidget);
  });
}
