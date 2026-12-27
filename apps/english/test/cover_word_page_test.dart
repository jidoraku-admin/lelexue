import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/cover_word_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('遮词自测：选错给提示，选对翻开词牌，切换遮英文后重新开始', (tester) async {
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
    expect(find.byKey(const Key('cover-card')), findsOneWidget);
    expect(find.text('？？？'), findsOneWidget);
    expect(find.text('第 1 / 6 个'), findsOneWidget);
    final next = find.byKey(const Key('cover-next'));
    // 逐个点选项：错的出提示，对的翻开词牌并出现「下一个」。
    for (var i = 0; i < 3 && next.evaluate().isEmpty; i++) {
      await tester.tap(find.byKey(Key('cover-opt-$i')));
      await tester.pump();
      final msg = tester.widget<Text>(find.byKey(const Key('cover-message')));
      if (next.evaluate().isEmpty) {
        expect(msg.data, startsWith('不对，提示：'));
      }
    }
    expect(next, findsOneWidget);
    expect(find.text('？？？'), findsNothing, reason: '选对后词牌没翻开');
    await tester.ensureVisible(next);
    await tester.tap(next);
    await tester.pump();
    expect(find.text('第 2 / 6 个'), findsOneWidget);
    await tester.tap(find.byKey(const Key('cover-en')));
    await tester.pump();
    expect(find.text('第 1 / 6 个'), findsOneWidget);
    expect(find.text('？？？'), findsOneWidget);
  });
}
