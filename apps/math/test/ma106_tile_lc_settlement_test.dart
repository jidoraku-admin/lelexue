// MA-106：方块拼放、消行两个玩法走到结算页，能看到乐乐、星级。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/line_clear_page.dart';
import 'package:lelexue_math/build/tile_judge.dart';
import 'package:lelexue_math/build/tile_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

const _src = '{"items": []}';

void main() {
  testWidgets('拼放题目加载后不留「加载题目」，也不再套第二层标题（MA-108）', (t) async {
    await t.pumpWidget(
      MaterialApp(home: TilePracticeLoader(loadSource: () async => _src)),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('加载题目'), findsNothing);
    expect(find.textContaining('方块拼放'), findsNothing);
    expect(find.byKey(const Key('tile-rest')), findsOneWidget);
  });

  final cases = <String, Widget>{
    'tile': const TileSeriesPage(items: []),
    'lc': const LineClearSeriesPage(items: []),
  };
  cases.forEach((prefix, page) {
    testWidgets('$prefix 走到结算页能看到乐乐、星级', (t) async {
      await t.pumpWidget(MaterialApp(home: Scaffold(body: page)));
      expect(find.byKey(Key('$prefix-rest')), findsOneWidget);
      expect(find.byKey(Key('$prefix-summary')), findsOneWidget);
      expect(find.byType(Mascot), findsOneWidget);
      expect(find.byType(LxStars), findsOneWidget);
      expect(find.text('再玩一组'), findsOneWidget);
    });
  });

  testWidgets('拼放「平均分成 6 格」的整条画成 1×6，不多画行列', (t) async {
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
    final box = t.getSize(find.byKey(const Key('tile-board')));
    expect(box.width, 6 * 40.0);
    expect(box.height, 40.0);
  });

  testWidgets('lc 放完后「完成」在题目上方，进结算页「学到了」有本题讲解', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LineClearSeriesPage(
            items: [
              LineClearItem(
                id: 'x',
                prompt: '同分母相加',
                capacities: [5],
                pieces: [3, 2],
                knowledgePointId: 'math.g3.v1.u06.k006',
              ),
            ],
          ),
        ),
      ),
    );
    for (var i = 0; i < 2; i++) {
      await t.tap(find.byKey(const Key('lc-piece-0')));
      await t.tap(find.byKey(const Key('lc-row-0')));
      await t.pump();
    }
    // 「完成」放在题目上方，不用滚到底
    expect(find.byKey(const Key('lc-next')), findsOneWidget);
    await t.tap(find.byKey(const Key('lc-next')));
    await t.pump();
    expect(find.byKey(const Key('lc-summary')), findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    // 「学到了」标题是「消行第 1 关」，不含题目 id
    expect(find.text('消行第 1 关'), findsOneWidget);
    expect(find.text('x'), findsNothing);
    expect(
      lineClearLearnedHint(
        const LineClearItem(
          id: 'x',
          prompt: '同分母相加',
          capacities: [5],
          pieces: [3, 2],
          knowledgePointId: 'k',
        ),
      ),
      contains('每行要凑满 5 格'),
    );
  });

  testWidgets('tile 进结算页「学到了」标题是「拼放第 1 关」，不含题目 id', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Material(
          child: Align(
            alignment: Alignment.topLeft,
            child: TileSeriesPage(
              items: [
                TileItem(
                  id: 'tile-secret-id',
                  prompt: '拼满一格',
                  target: {(0, 0)},
                  pieces: [
                    TilePiece(id: 'a', cells: [(0, 0)]),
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
    await t.tap(find.byKey(const Key('tile-count-1')));
    await t.pump();
    await t.tap(find.byKey(const Key('tile-check')));
    await t.pump();
    await t.tap(find.byKey(const Key('tile-next')));
    await t.pump();
    expect(find.byKey(const Key('tile-summary')), findsOneWidget);
    expect(find.text('拼放第 1 关'), findsOneWidget);
    expect(find.text('tile-secret-id'), findsNothing);
  });
}
