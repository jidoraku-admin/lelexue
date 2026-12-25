// MA-109：方块拼放 390×844 下玩到第 3 关，数字选项在屏内可点；「下一关」固定、出现时不位移。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/tile_judge.dart';
import 'package:lelexue_math/build/tile_page.dart';
import 'package:material_ui/material_ui.dart';

TileItem _item(String id, int cols) => TileItem(
  id: id,
  prompt: '把涂色的 $cols 格拼满。',
  target: {for (var c = 0; c < cols; c++) (0, c)},
  pieces: [
    TilePiece(id: 'a', cells: [for (var c = 0; c < cols ~/ 2; c++) (0, c)]),
    TilePiece(id: 'b', cells: [for (var c = 0; c < cols ~/ 2; c++) (0, c)]),
  ],
  knowledgePointId: 'math.g3.v1.u06.k005',
);

void main() {
  testWidgets('390×844 玩到第 3 关：选项与拼块在屏内，下一关固定', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TileSeriesPage(
            items: [_item('i1', 4), _item('i2', 6), _item('i3', 8)],
          ),
        ),
      ),
    );
    const screen = Rect.fromLTWH(0, 0, 390, 844);
    Future<void> play(int cols) async {
      for (final (id, col) in [('a', 0), ('b', cols ~/ 2)]) {
        await t.tap(find.byKey(Key('tile-pick-$id')));
        await t.pump();
        await t.tap(find.byKey(Key('tile-cell-0-$col')));
        await t.pump();
      }
      await t.tap(find.byKey(Key('tile-count-$cols')));
      await t.pump();
      final before = t.getTopLeft(find.byKey(const Key('tile-board'))).dy;
      await t.tap(find.byKey(const Key('tile-check')));
      await t.pump();
      expect(t.getTopLeft(find.byKey(const Key('tile-board'))).dy, before);
      expect(find.byKey(const Key('tile-next')), findsOneWidget);
      expect(
        screen.contains(t.getCenter(find.byKey(const Key('tile-next')))),
        isTrue,
      );
    }

    for (final cols in [4, 6]) {
      await play(cols);
      await t.tap(find.byKey(const Key('tile-next')));
      await t.pump();
    }
    expect(find.text('第 3 / 3 关'), findsOneWidget);
    for (final k in ['tile-pick-a', 'tile-pick-b', 'tile-count-8']) {
      final r = t.getRect(find.byKey(Key(k)));
      expect(screen.contains(r.center), isTrue, reason: k);
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma109_tile_level3.png'),
    );
    await play(8);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma109_tile_level3_done.png'),
    );
    await t.tap(find.byKey(const Key('tile-next')));
    await t.pump();
    expect(find.byKey(const Key('tile-rest')), findsOneWidget);
  });
}
