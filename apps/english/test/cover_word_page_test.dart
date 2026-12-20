import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/cover_word_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('遮中文时点词翻开，切换遮英文后重新遮住', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: CoverWordPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('？？？'), findsWidgets);
    final before = find.text('？？？').evaluate().length;
    await tester.tap(find.byKey(const Key('cover-item-0')));
    await tester.pump();
    expect(find.text('？？？').evaluate().length, before - 1);
    await tester.tap(find.byKey(const Key('cover-en')));
    await tester.pump();
    expect(find.text('？？？').evaluate().length, before);
  });
}
