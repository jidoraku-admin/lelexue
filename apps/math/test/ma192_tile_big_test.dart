// MA-192：方块拼放第 3 关（4×8，共 32 格）——拼块不被压扁、不被数字区盖住，拖到哪格落哪格。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/tile_judge.dart';
import 'package:lelexue_math/build/tile_page.dart';
import 'package:material_ui/material_ui.dart';

TileItem _big() => TileItem(
  id: 'big',
  prompt: '4×8 可以拆成 4×5 和 4×3。把这两块拼成 4 行 8 列。',
  target: {
    for (var r = 0; r < 4; r++)
      for (var c = 0; c < 8; c++) (r, c),
  },
  pieces: [
    TilePiece(
      id: 'p1',
      cells: [
        for (var r = 0; r < 4; r++)
          for (var c = 0; c < 5; c++) (r, c),
      ],
    ),
    TilePiece(
      id: 'p2',
      cells: [
        for (var r = 0; r < 4; r++)
          for (var c = 0; c < 3; c++) (r, c),
      ],
    ),
  ],
  knowledgePointId: 'math.g3.v1.u04.k001',
);

void main() {
  for (final size in const [Size(390, 844), Size(360, 640)]) {
    testWidgets(
      '${size.width.toInt()}×${size.height.toInt()}：大题拼块完整可见、可拖到指定格',
      (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(body: TileSeriesPage(items: [_big()])),
          ),
        );
        final chips = t.getRect(find.byKey(const Key('tile-count-ask')));
        for (final id in ['p1', 'p2']) {
          final r = t.getRect(find.byKey(Key('tile-pick-$id')));
          expect(r.height, greaterThanOrEqualTo(60), reason: '$id 被压扁 $r');
          expect(r.bottom, lessThanOrEqualTo(chips.top), reason: '$id 被数字区盖住');
          expect(r.top, greaterThan(0), reason: id);
        }
        // 拖 p1 到第 1 行第 1 列：松手时拼块左上角对着哪一格就落哪一格。
        final cell = t.getRect(find.byKey(const Key('tile-cell-0-0')));
        final piece = t.getRect(find.byKey(const Key('tile-piece-p1')));
        final g = await t.startGesture(piece.center);
        await g.moveBy(const Offset(0, -10));
        await g.moveTo(cell.topLeft + (piece.center - piece.topLeft));
        await g.up();
        await t.pump();
        expect(find.byKey(const Key('tile-piece-p1')), findsNothing);
        final c04 = t.getRect(find.byKey(const Key('tile-cell-3-4')));
        expect(find.bySemanticsLabel('第4行第5列，已摆方块'), findsOneWidget);
        expect(c04.width, greaterThan(0));
        expect(find.bySemanticsLabel('第1行第6列，已摆方块'), findsNothing);
      },
    );
  }
}
