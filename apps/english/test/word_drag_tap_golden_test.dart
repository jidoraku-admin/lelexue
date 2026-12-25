import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/word_drag_round.dart';
import 'package:lelexue_english/ui/en_drag_build_view.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-406：决定 0094 验收口径——词卡拖拼 5 字母点选入格后的截图（golden）。
void main() {
  testWidgets('词卡拖拼：点选 3 个字母后（5 字母槽与检查钮间距）', (tester) async {
    tester.view.physicalSize = const Size(600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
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
          body: SingleChildScrollView(
            child: RepaintBoundary(
              key: const ValueKey('golden'),
              child: EnBuildView(
                engine: round.engine,
                onSubmitted: (r) => round.noteResult(r.completed),
              ),
            ),
          ),
        ),
      ),
    );
    for (final l in ['a', 'p', 'p']) {
      await tester.tap(
        find
            .descendant(
              of: find.byKey(const ValueKey('en-drag-tray')),
              matching: find.text(l),
            )
            .first,
      );
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 500));
    await expectLater(
      find.byKey(const ValueKey('golden')),
      matchesGoldenFile('goldens/word_drag_tap.png'),
    );
  });
}
