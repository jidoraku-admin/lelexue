// MA-138：点「摆好了」前后按钮位置不变；拼满后能走到结算页。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/tile_judge.dart';
import 'package:lelexue_math/build/tile_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('未拼满点摆好了：按钮不下移；拼满后到结算', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final item = TileItem(
      id: 'i1',
      prompt: '把涂色的 3×2 格拼满。',
      target: {for (var r = 0; r < 2; r++) for (var c = 0; c < 3; c++) (r, c)},
      pieces: [
        TilePiece(id: 'a', cells: [for (var c = 0; c < 3; c++) (0, c)]),
        TilePiece(id: 'b', cells: [for (var c = 0; c < 3; c++) (0, c)]),
      ],
      knowledgePointId: 'math.g3.v1.u06.k005',
    );
    await t.pumpWidget(
      MaterialApp(home: Scaffold(body: TileSeriesPage(items: [item]))),
    );
    Offset btn() => t.getTopLeft(find.byKey(const Key('tile-check')));
    final y0 = btn().dy;
    await t.tap(find.byKey(const Key('tile-pick-a')));
    await t.pump();
    await t.tap(find.byKey(const Key('tile-cell-0-0')));
    await t.pump();
    await t.tap(find.byKey(const Key('tile-count-3')));
    await t.pump();
    expect(btn().dy, y0);
    await t.tap(find.byKey(const Key('tile-check')));
    await t.pump();
    expect(find.byKey(const Key('tile-feedback')), findsOneWidget);
    expect(btn().dy, y0);
    await t.tap(find.byKey(const Key('tile-pick-b')));
    await t.pump();
    await t.tap(find.byKey(const Key('tile-cell-1-0')));
    await t.pump();
    await t.tap(find.byKey(const Key('tile-count-6')));
    await t.pump();
    await t.tap(find.byKey(const Key('tile-check')));
    await t.pump();
    expect(btn().dy, y0);
    await t.tap(find.byKey(const Key('tile-next')));
    await t.pump();
    expect(find.byKey(const Key('tile-next')), findsNothing);
  });
}
