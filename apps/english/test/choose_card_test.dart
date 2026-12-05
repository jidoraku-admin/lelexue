import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/choose_card.dart';

Widget _card(List<int> chosen, {String? stem, Widget? pic}) => MaterialApp(
  home: Scaffold(
    body: ChooseCard(
      stemText: stem,
      stemWidget: pic,
      options: const ['cat', 'dog', 'pig'],
      onChoose: chosen.add,
    ),
  ),
);

void main() {
  testWidgets('显示题干与全部选项', (tester) async {
    await tester.pumpWidget(_card([], stem: 'Which is a cat?'));
    expect(find.text('Which is a cat?'), findsOneWidget);
    for (final o in ['cat', 'dog', 'pig']) {
      expect(find.text(o), findsOneWidget);
    }
  });

  testWidgets('看图题显示传入的图片组件，无文字题干', (tester) async {
    await tester.pumpWidget(
      _card([], pic: const Icon(Icons.pets, key: Key('pic'))),
    );
    expect(find.byKey(const Key('pic')), findsOneWidget);
    expect(find.byKey(const Key('ch-stem')), findsNothing);
  });

  testWidgets('选项只能选一次并回调索引', (tester) async {
    final chosen = <int>[];
    await tester.pumpWidget(_card(chosen));
    await tester.tap(find.byKey(const Key('ch-option-2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('ch-option-0')));
    await tester.pump();
    expect(chosen, [2]);
  });
}
