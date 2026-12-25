// MA-112：方块消行 390×844 玩完第 1 关，「下一关」固定在底部，页面其他元素不位移。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/line_clear_page.dart';
import 'package:material_ui/material_ui.dart';

LineClearItem _item(String id) => LineClearItem(
  id: id,
  prompt: '把 5 份凑满一行。',
  capacities: const [5],
  pieces: const [3, 2],
  knowledgePointId: 'math.g3.v1.u06.k006',
);

void main() {
  testWidgets('390×844 玩完第 1 关：下一关在底部，其他元素不位移', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LineClearSeriesPage(items: [_item('a'), _item('b')]),
        ),
      ),
    );
    final progress = find.byKey(const Key('lc-progress'));
    final piece = find.byKey(const Key('lc-piece-0'));
    final progressBefore = t.getTopLeft(progress);
    final pieceBefore = t.getTopLeft(piece);
    expect(find.byKey(const Key('lc-next')), findsNothing);
    for (var i = 0; i < 2; i++) {
      await t.tap(piece);
      await t.tap(find.byKey(const Key('lc-row-0')));
      await t.pump();
    }
    await t.pump(const Duration(seconds: 1));
    final next = find.byKey(const Key('lc-next'));
    expect(next, findsOneWidget);
    expect(t.getTopLeft(progress), progressBefore);
    final r = t.getRect(next);
    expect(r.center.dy, greaterThan(844 - 80));
    expect(const Rect.fromLTWH(0, 0, 390, 844).contains(r.center), isTrue);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma112_line_clear_done.png'),
    );
    await t.tap(next);
    await t.pump();
    expect(find.text('第 2 / 2 关'), findsOneWidget);
    expect(t.getTopLeft(piece), pieceBefore);
  });
}
