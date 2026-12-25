import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/crossword_page.dart';
import 'package:lelexue_english/ui/en_tile.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('交叉填字页：能打开、点字母不崩', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: CrosswordPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('crossword-grid')), findsOneWidget);
    expect(find.byKey(const ValueKey('finger-hint')), findsOneWidget);
    await tester.tap(find.byType(EnTile).first);
    await tester.pump();
    expect(find.byKey(const ValueKey('crossword-clues')), findsOneWidget);
  });
}
