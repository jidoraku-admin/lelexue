import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/spot_items.dart';
import 'package:lelexue_chinese/ui/spot_page.dart';

import 'package:material_ui/material_ui.dart';

// CH-205：文字找茬进度条随改错更新。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('文字找茬：改完一篇进度条记已完成，不再停在第 0 题', (t) async {
    final passages = <SpotPassage>[
      for (var i = 0; i < 2; i++)
        SpotPassage(
          id: 'p$i',
          unit: 1,
          text: '今天天汽很好',
          errors: const [
            SpotError(at: 3, wrong: '汽', right: '气', options: ['气', '汽']),
          ],
        ),
    ];
    await t.pumpWidget(
      MaterialApp(
        home: SpotPage(passages: passages, onAnswer: (_) {}, onExit: () {}),
      ),
    );
    expect(find.text('第 0 / 2 题'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('spot-char-3')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('spot-opt-气')));
    await t.pump();
    expect(find.text('第 1 / 2 题'), findsOneWidget);
  });
}
