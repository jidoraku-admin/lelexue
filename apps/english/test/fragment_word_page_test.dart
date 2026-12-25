import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/fragment_word_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('碎片拼词页：能打开、点碎片不崩', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: FragmentWordPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('fragment-word-list')), findsOneWidget);
    expect(find.byKey(const ValueKey('finger-hint')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('fragment-chip-0')));
    await tester.pump();
    expect(find.byKey(const ValueKey('fragment-word-built')), findsOneWidget);
  });
}
