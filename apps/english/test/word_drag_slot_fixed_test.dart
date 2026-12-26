import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/word_drag_round.dart';
import 'package:lelexue_english/ui/en_drag_build_view.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-410：点走托盘里的字母块、托盘变矮时，字槽与检查钮的 y 不变。
void main() {
  testWidgets('点走托盘里的块，字槽和检查钮 y 不变', (tester) async {
    final round = WordDragRound(
      items: const [
        WordDragItem(
          id: 'apple',
          word: 'apple',
          parts: ['a', 'p', 'p', 'l', 'e'],
          zh: '苹果',
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: EnBuildView(engine: round.engine)),
        ),
      ),
    );
    double slotY() =>
        tester.getTopLeft(find.byKey(const ValueKey('slot-s0'))).dy;
    double checkY() => tester.getTopLeft(find.text('检查')).dy;
    final y0 = slotY();
    final c0 = checkY();
    for (final l in ['a', 'p', 'p', 'l', 'e']) {
      await tester.tap(
        find
            .descendant(
              of: find.byKey(const ValueKey('en-drag-tray')),
              matching: find.text(l),
            )
            .first,
      );
      await tester.pump();
      expect(slotY(), y0, reason: '放 $l 后字槽 y 变了');
      expect(checkY(), c0, reason: '放 $l 后检查钮 y 变了');
    }
  });
}
