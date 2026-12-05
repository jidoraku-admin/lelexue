import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/passage_card.dart';

Widget _card(List<int> chosen, {String? question}) => MaterialApp(
  home: Scaffold(
    body: PassageCard(
      passage: 'I have a cat. It is white.',
      question: question,
      options: const ['True', 'False'],
      onChoose: chosen.add,
    ),
  ),
);

void main() {
  testWidgets('显示短文、问题与全部选项', (tester) async {
    await tester.pumpWidget(_card([], question: 'The cat is black.'));
    expect(find.text('I have a cat. It is white.'), findsOneWidget);
    expect(find.text('The cat is black.'), findsOneWidget);
    expect(find.text('True'), findsOneWidget);
    expect(find.text('False'), findsOneWidget);
  });

  testWidgets('无问题时不显示问题区', (tester) async {
    await tester.pumpWidget(_card([]));
    expect(find.byKey(const Key('ps-question')), findsNothing);
  });

  testWidgets('选项只能选一次并回调索引', (tester) async {
    final chosen = <int>[];
    await tester.pumpWidget(_card(chosen));
    await tester.tap(find.byKey(const Key('ps-option-1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('ps-option-0')));
    await tester.pump();
    expect(chosen, [1]);
  });
}
