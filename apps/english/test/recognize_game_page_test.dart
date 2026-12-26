import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/recognize_from_unit.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/game_hub_page.dart';
import 'package:lelexue_english/ui/recognize_game_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('由词表出题：答案在候选里，候选 4 个且不重复', () {
    final words = [
      for (final w in ['cat', 'dog', 'pig', 'cow', 'hen'])
        Word(en: w, zh: 'zh-$w', page: 1),
    ];
    final qs = recognizeQuestionsFromWords(words, random: Random(1));
    expect(qs.length, 5);
    for (final q in qs) {
      expect(q.options.length, 4);
      expect(q.options.toSet().length, 4);
      expect(q.id, 'rec-${q.options[q.answerIndex]}');
    }
  });

  test('词少于 3 个不出题', () {
    expect(
      recognizeQuestionsFromWords([const Word(en: 'a', zh: '一', page: 1)]),
      isEmpty,
    );
  });

  // EN-T-513：看图选词（布局偏左、提示被截）真玩评分不合格，游戏大厅已下线；页面仍可直接打开。
  testWidgets('游戏大厅不再列出看图选词；页面直接打开仍可答题', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: GameHubPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    expect(find.text('看图选词'), findsNothing);
    await tester.pumpWidget(
      const MaterialApp(
        home: RecognizeGamePage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('rec-option-0')), findsOneWidget);
  });
}
