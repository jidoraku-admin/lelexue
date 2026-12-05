import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/dialogue_card.dart';

Widget _card(List<int> chosen) => MaterialApp(
  home: Scaffold(
    body: DialogueCard(
      lineBefore: 'How are you?',
      lineAfter: 'Good. Let us go.',
      options: const ['I am fine.', 'Yes, I do.', 'Thank you.'],
      onChoose: chosen.add,
    ),
  ),
);

void main() {
  testWidgets('显示两句对话与空位及全部选项', (tester) async {
    await tester.pumpWidget(_card([]));
    expect(find.text('How are you?'), findsOneWidget);
    expect(find.text('Good. Let us go.'), findsOneWidget);
    expect(find.text('______'), findsOneWidget);
    expect(find.text('I am fine.'), findsOneWidget);
  });

  testWidgets('选定后空位填入所选句子，且只能选一次', (tester) async {
    final chosen = <int>[];
    await tester.pumpWidget(_card(chosen));
    await tester.tap(find.byKey(const Key('dl-option-0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('dl-option-1')));
    await tester.pump();
    expect(chosen, [0]);
    expect(find.text('______'), findsNothing);
    expect(
      tester.widget<Text>(find.byKey(const Key('dl-blank'))).data,
      'I am fine.',
    );
  });
}
