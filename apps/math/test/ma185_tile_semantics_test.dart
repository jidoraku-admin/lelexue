// MA-185 ⑨：方块拼放的格子与拼块在语义树里有文字。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/tile_judge.dart';
import 'package:lelexue_math/build/tile_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('格子与拼块有语义文字', (t) async {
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
    final h = t.ensureSemantics();
    await t.pumpWidget(
      MaterialApp(home: Scaffold(body: TileSeriesPage(items: [item]))),
    );
    expect(find.bySemanticsLabel('第1行第1列，空格'), findsOneWidget);
    expect(find.bySemanticsLabel('拼块，共3格'), findsNWidgets(2));
    await t.tap(find.byKey(const Key('tile-pick-a')));
    await t.pump();
    await t.tap(find.byKey(const Key('tile-cell-0-0')));
    await t.pump();
    expect(find.bySemanticsLabel('第1行第1列，已摆方块'), findsOneWidget);
    h.dispose();
  });
}
