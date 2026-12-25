// MA-138：方块拼放 390×844 golden——点「摆好了」后拼块上的 3×2 格线看得清。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/tile_judge.dart';
import 'package:lelexue_math/build/tile_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('点摆好了后拼块格线 golden', (t) async {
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
    await t.tap(find.byKey(const Key('tile-pick-a')));
    await t.pump();
    await t.tap(find.byKey(const Key('tile-cell-0-0')));
    await t.pump();
    await t.tap(find.byKey(const Key('tile-count-3')));
    await t.pump();
    await t.tap(find.byKey(const Key('tile-check')));
    await t.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma138_tile_checked.png'),
    );
  });
}
