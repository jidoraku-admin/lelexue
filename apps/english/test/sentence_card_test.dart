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

  testWidgets('卡片显示结构、用法与例句', (tester) async {
    final card = SentenceCard(
      pattern: "I'm ___.",
      usage: '介绍自己',
      examples: ["I'm Amy.", "I'm Mike."],
    );
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: SentenceCardView(card: card))),
    );
    expect(find.text("I'm ___."), findsOneWidget);
    expect(find.byKey(const Key('sc-usage')), findsOneWidget);
    expect(find.byKey(const Key('sc-example-1')), findsOneWidget);
  });
}
