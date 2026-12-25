import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/word_drag_round.dart';
import 'package:lelexue_english/ui/en_drag_build_view.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-406：词卡拖拼点选入格。点块进下一个空槽、点已放的块退回；5 字母槽与检查钮留足间距。
void main() {
  testWidgets('点字母块依次入格，点已放的块退回，点检查拼对', (tester) async {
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
    var submitted = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: EnBuildView(
              engine: round.engine,
              onSubmitted: (r) {
                submitted++;
                round.noteResult(r.completed);
              },
            ),
          ),
        ),
      ),
    );

    Finder tray(String l) => find.descendant(
      of: find.byKey(const ValueKey('en-drag-tray')),
      matching: find.text(l),
    );
    Finder slotText(int i, String l) => find.descendant(
      of: find.byKey(ValueKey('slot-s$i')),
      matching: find.text(l),
    );

    // 点 a → 进第 1 槽。
    await tester.tap(tray('a'));
    await tester.pump();
    expect(slotText(0, 'a'), findsOneWidget);
    // 点已放的 a 退回。
    await tester.tap(find.byKey(const ValueKey('slot-s0')));
    await tester.pump();
    expect(slotText(0, 'a'), findsNothing);
    expect(tray('a'), findsOneWidget);

    // 按 a p p l e 逐个点，全部点选入格。
    for (final l in ['a', 'p', 'p', 'l', 'e']) {
      await tester.tap(tray(l).first);
      await tester.pump();
    }
    for (var i = 0; i < 5; i++) {
      expect(
        find.descendant(
          of: find.byKey(ValueKey('slot-s$i')),
          matching: find.byType(Text),
        ),
        findsOneWidget,
        reason: '槽 $i 已有块',
      );
    }

    // 5 个字母分两行：第二行槽与检查钮至少隔 30。
    final lastSlot = tester.getRect(find.byKey(const ValueKey('slot-s4')));
    final check = tester.getRect(find.text('检查'));
    expect(check.top - lastSlot.bottom, greaterThanOrEqualTo(30));

    await tester.tap(find.text('检查'));
    await tester.pump();
    expect(submitted, 1);
    expect(round.wordDone, isTrue);
  });
}
