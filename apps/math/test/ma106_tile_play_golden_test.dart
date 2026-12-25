// MA-106（决定 0094）：方块拼放真点着玩完一关到结算页的 golden 图——含乐乐、星级、下一步。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/build/tile_judge.dart';
import 'package:lelexue_math/build/tile_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  testWidgets('拼放点着玩完一关到结算页 golden', (t) async {
    t.view.physicalSize = const Size(800, 1200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MathStepFlow(
            isLast: false,
            onNext: () {},
            child: const TileSeriesPage(
              items: [
                TileItem(
                  id: 'x',
                  prompt: '一条平均分成 2 格，把涂色的 2 格拼满。',
                  target: {(0, 0), (0, 1)},
                  pieces: [
                    TilePiece(id: 'a', cells: [(0, 0), (0, 1)]),
                  ],
                  knowledgePointId: 'math.g3.v1.u06.k005',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await t.tap(find.byKey(const Key('tile-pick-a')));
    await t.pump();
    await t.tap(find.byKey(const Key('tile-cell-0-0')));
    await t.pump();
    await t.tap(find.byKey(const Key('tile-count-2')));
    await t.pump();
    await t.tap(find.byKey(const Key('tile-check')));
    await t.pump();
    await t.tap(find.byKey(const Key('tile-next')));
    await t.pumpAndSettle();
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.text('下一步'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma106_tile_play_settlement.png'),
    );
  });
}
