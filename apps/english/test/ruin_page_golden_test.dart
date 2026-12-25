import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/ruin_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-392：决定 0094 验收口径——石墙缺口过程与结算页的 golden。
String _bank() => jsonEncode({
  'questions': [
    for (var i = 1; i <= 6; i++)
      {
        'id': 'r$i',
        'itemType': 'choose',
        'stem': {'text': '题$i'},
        'options': [
          {'text': '对'},
          {'text': '错'},
        ],
        'answer': {'kind': 'choice', 'index': 0},
        'explanation': {'text': '解释$i'},
      },
  ],
});

Widget _page() => MaterialApp(
  home: RuinPage(
    assetPath: 'assets/data/pep/unit1.json',
    bankSource: _bank(),
    today: DateTime(2026, 12, 13),
  ),
);

Future<void> _start(WidgetTester tester) async {
  tester.view.physicalSize = const Size(900, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_page());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('石墙：答错留灰色裂缝、答对嵌回金石板', (tester) async {
    await _start(tester);
    await tester.tap(find.text('错'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('对'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ruin_wall_progress.png'),
    );
  });

  testWidgets('石墙第一行：全对「已修复」', (tester) async {
    await _start(tester);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('对'));
      await tester.pumpAndSettle();
    }
    expect(find.text('已修复'), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ruin_wall_fixed.png'),
    );
  });

  testWidgets('石墙第一行：有答错「还有裂缝」', (tester) async {
    await _start(tester);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text(i == 0 ? '错' : '对'));
      await tester.pumpAndSettle();
    }
    expect(find.text('还有裂缝'), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ruin_wall_cracked.png'),
    );
  });
}
