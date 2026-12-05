import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/sentence_card.dart';
import 'package:lelexue_english/ui/sentence_card_view.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('句型、用法、例句缺一不可', () {
    expect(
      () => SentenceCard(pattern: ' ', usage: 'a', examples: ['b']),
      throwsArgumentError,
    );
    expect(
      () => SentenceCard(pattern: 'a', usage: 'b', examples: []),
      throwsArgumentError,
    );
    expect(
      () => SentenceCard(pattern: 'a', usage: 'b', examples: [' ']),
      throwsArgumentError,
    );
  });

  test('Unit 1 讲解卡与句型数据逐条一致', () {
    final json = jsonDecode(
      File('../../docs/data/english-g3a-sentences.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final expected = ((json['units'] as Map)['Unit 1'] as List).cast<String>();
    expect(unit1SentenceCards.map((c) => c.pattern).toList(), expected);
  });

  testWidgets('卡片显示结构、用法与例句', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SentenceCardView(card: unit1SentenceCards[4])),
      ),
    );
    expect(find.text("I'm ___."), findsOneWidget);
    expect(find.byKey(const Key('sc-usage')), findsOneWidget);
    expect(find.byKey(const Key('sc-example-1')), findsOneWidget);
  });
}
