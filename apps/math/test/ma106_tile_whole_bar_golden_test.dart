// MA-106：「平均分成 6 格」的整条拼放板子画成 1×6（决定 0094：截图 = golden）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/tile_judge.dart';
import 'package:lelexue_math/build/tile_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('整条平均分成 6 格：板子画成一整条', (t) async {
    t.view.physicalSize = const Size(900, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TilePracticePage(
            item: TileItem(
              id: 'w',
              prompt: '一条平均分成 6 格，要拼出 4/6：把涂色的 4 格拼满。',
              target: {(0, 0), (0, 1), (0, 2), (0, 3)},
              pieces: [
                TilePiece(id: 'p1', cells: [(0, 0), (0, 1)]),
                TilePiece(id: 'p2', cells: [(0, 0)]),
                TilePiece(id: 'p3', cells: [(0, 0)]),
              ],
            ),
          ),
        ),
      ),
    );
    await t.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma106_tile_whole_bar.png'),
    );
  });
}
